# frozen_string_literal: true
# ==============================================================================
# ESN General Assembly Discourse CLI Helper (/tmp/forum_cli.rb)
# Usage:
#   docker exec -i -u discourse discourse_dev bash -lc \
#     "cd /src && bundle exec rails runner /tmp/forum_cli.rb <subcommand> [args...]"
# ==============================================================================

require "json"
require "base64"

def fail_with(msg, code = 1)
  warn JSON.generate({ error: msg })
  exit(code)
end

def find_user!(username)
  clean = username.to_s.sub(/\A@/, "")
  User.find_by(username: clean) || fail_with("User not found: #{clean}")
end

def find_topic!(topic_id)
  Topic.where(deleted_at: nil).find_by(id: topic_id.to_i) || fail_with("Topic not found: #{topic_id}")
end

def find_post!(topic, post_number)
  topic.posts.where(deleted_at: nil).find_by(post_number: post_number.to_i) ||
    fail_with("Post ##{post_number} not found in Topic ##{topic.id}")
end

def admin_user
  @admin_user ||= User.find_by(username: "admin") || User.where(admin: true).where("id > 0").first || Discourse.system_user
end

def extract_flags(argv)
  flags = {}
  positional = []
  argv.each do |arg|
    if arg == "--wiki"
      flags[:wiki] = true
    elsif arg == "--json"
      flags[:json] = true
    elsif arg.start_with?("--file=")
      flags[:file] = arg.sub(/\A--file=/, "")
    else
      positional << arg
    end
  end
  [flags, positional]
end

def read_input_body(flags)
  raw =
    if flags[:file]
      File.read(flags[:file], encoding: "UTF-8")
    else
      STDIN.read.force_encoding("UTF-8")
    end
  # Strip UTF-8 BOM if piped from Windows PowerShell
  raw.sub(/\A\uFEFF/, "").gsub("\r\n", "\n")
end

def decode_title_arg(arg)
  return nil if arg.nil? || arg.strip.empty? || arg == "-" || arg == "--stdin-title"
  if arg.start_with?("b64:")
    Base64.decode64(arg.sub(/\Ab64:/, "")).force_encoding("UTF-8").strip
  else
    arg.strip
  end
end

def extract_header_from_body(body, prefix)
  lines = body.lines
  if lines.first && lines.first.start_with?(prefix)
    val = lines.shift.sub(/\A#{Regexp.escape(prefix)}/, "").strip
    # Drop a single blank separator line if present
    lines.shift if lines.first && lines.first.strip.empty?
    [val, lines.join]
  else
    [nil, body]
  end
end

flags, args = extract_flags(ARGV)
cmd = args.shift

case cmd
when "list-topics"
  topics = Topic
    .where(archetype: Archetype.default, deleted_at: nil)
    .where.not(category_id: nil)
    .includes(:category, :tags, :posts)
    .order(:id)

  # Exclude category "About the ..." definition topics
  cat_def_ids = Category.pluck(:topic_id).compact

  result = topics.reject { |t| cat_def_ids.include?(t.id) }.map do |t|
    regular_posts = t.posts.select { |p| p.deleted_at.nil? && p.post_type == Post.types[:regular] }
    wiki_posts = regular_posts.select(&:wiki).map { |p| { post_number: p.post_number, version: p.version, revisions: p.revisions.count } }
    solved_post_number =
      if t.respond_to?(:solved) && t.solved
        t.solved.answer_posts.first&.post_number
      elsif (sid = t.custom_fields["accepted_answer_post_id"])
        regular_posts.find { |p| p.id == sid.to_i }&.post_number
      end
    assigned_to =
      if defined?(Assignment)
        a = Assignment.find_by(target_id: t.id, target_type: "Topic", active: true)
        a&.assigned_to&.username
      end

    {
      id: t.id,
      title: t.title,
      category_slug: t.category&.slug,
      posts_count: regular_posts.size,
      tags: t.tags.map(&:name),
      wiki_posts: wiki_posts,
      solved_post_number: solved_post_number,
      assigned_to: assigned_to
    }
  end

  puts JSON.pretty_generate(result)

when "read-topic"
  topic_id = args.shift || fail_with("Usage: read-topic <topic_id> [--json]")
  topic = find_topic!(topic_id)
  posts = topic.posts.where(deleted_at: nil).order(:post_number).includes(:user, :revisions)

  solved_post_ids =
    if topic.respond_to?(:solved) && topic.solved
      topic.solved.answer_posts.pluck(:id)
    elsif (sid = topic.custom_fields["accepted_answer_post_id"])
      [sid.to_i]
    else
      []
    end
  assigned_to =
    if defined?(Assignment)
      Assignment.find_by(target_id: topic.id, target_type: "Topic", active: true)&.assigned_to&.username
    end

  post_data = posts.map do |p|
    polls =
      if defined?(Poll)
        Poll.where(post_id: p.id).includes(:poll_options).map do |poll|
          opts = poll.poll_options.order(:id).each_with_index.map do |opt, idx|
            votes = PollVote.where(poll_id: poll.id, poll_option_id: opt.id).count
            { index: idx, text: opt.html.gsub(/<[^>]+>/, "").strip, votes: votes }
          end
          {
            name: poll.name,
            type: poll.type,
            voters: PollVote.where(poll_id: poll.id).select(:user_id).distinct.count,
            options: opts
          }
        end
      else
        []
      end

    policy_info = nil
    if defined?(PostPolicy) && (pp = PostPolicy.find_by(post_id: p.id))
      accepted_users =
        if defined?(PolicyUser)
          PolicyUser.where(post_policy_id: pp.id, revoked_at: nil).includes(:user).map { |pu| pu.user&.username }.compact
        else
          []
        end
      policy_info = { version: pp.version, accepted_count: accepted_users.size, accepted_by: accepted_users }
    end

    event_info = nil
    event_cls =
      if defined?(DiscourseEvents::Events::Event)
        DiscourseEvents::Events::Event
      elsif defined?(DiscoursePostEvent::Event)
        DiscoursePostEvent::Event
      end
    if event_cls && (ev = event_cls.find_by(id: p.id))
      invitees = ev.invitees.includes(:user).map { |inv| { username: inv.user&.username, status: inv.status } }
      event_info = { name: ev.name, starts_at: ev.original_starts_at, ends_at: ev.original_ends_at, invitees: invitees }
    end

    {
      post_number: p.post_number,
      username: p.user&.username,
      post_type: p.post_type,
      wiki: p.wiki,
      version: p.version,
      revisions_count: p.revisions.count,
      likes: p.like_count,
      is_solved: solved_post_ids.include?(p.id),
      polls: polls,
      policy: policy_info,
      event: event_info,
      raw: p.raw
    }
  end

  if flags[:json]
    puts JSON.pretty_generate({
      id: topic.id,
      title: topic.title,
      category_slug: topic.category&.slug,
      tags: topic.tags.map(&:name),
      assigned_to: assigned_to,
      posts: post_data
    })
  else
    puts "=== Topic ##{topic.id}: #{topic.title} ==="
    puts "Category: #{topic.category&.slug} | Tags: #{topic.tags.map(&:name).join(', ')} | Assigned: #{assigned_to || 'none'} | Posts: #{post_data.size}"
    puts "=" * 72
    post_data.each do |pd|
      badges = []
      badges << "WIKI(v#{pd[:version]}, revs=#{pd[:revisions_count]})" if pd[:wiki]
      badges << "SOLVED" if pd[:is_solved]
      badges << "likes=#{pd[:likes]}"
      puts "\n--- Post ##{pd[:post_number]} by @#{pd[:username]} [#{badges.join(' | ')}] ---"
      puts pd[:raw]
      pd[:polls].each do |pl|
        puts "  [POLL #{pl[:name]} (#{pl[:type]}), voters=#{pl[:voters]}]"
        pl[:options].each { |o| puts "    (#{o[:index]}) #{o[:text]} — #{o[:votes]} votes" }
      end
      if pd[:policy]
        puts "  [POLICY v#{pd[:policy][:version]}: accepted=#{pd[:policy][:accepted_count]} (#{pd[:policy][:accepted_by].join(', ')})]"
      end
      if pd[:event]
        puts "  [EVENT #{pd[:event][:name]} @ #{pd[:event][:starts_at]} | RSVPs=#{pd[:event][:invitees].size}]"
      end
    end
  end

when "create-topic"
  username = args.shift || fail_with("Usage: create-topic <username> <category_slug> <tags_csv> [title_or_-] [--wiki] [--file=path] < body")
  cat_slug = args.shift || fail_with("Missing category_slug")
  tags_csv = args.shift || ""
  title_arg = args.shift

  user = find_user!(username)
  cat = Category.find_by(slug: cat_slug) || fail_with("Category not found: #{cat_slug}")
  body = read_input_body(flags)

  stdin_title, body = extract_header_from_body(body, "TITLE:")
  title = stdin_title || decode_title_arg(title_arg)
  fail_with("Missing topic title (pass as arg or first line 'TITLE: ...' in STDIN)") if title.nil? || title.empty?
  fail_with("Empty topic body") if body.strip.empty?

  post = PostCreator.create!(
    user,
    title: title,
    raw: body.strip,
    category: cat.id,
    skip_validations: true,
    skip_guardian: true
  )
  topic = post.topic

  tags = tags_csv.split(",").map(&:strip).reject { |t| t.empty? || t == "-" || t == "none" }
  if tags.any?
    DiscourseTagging.tag_topic_by_names(topic, Guardian.new(admin_user), tags)
  end

  if flags[:wiki]
    post.update!(wiki: true)
  end

  puts JSON.generate({
    topic_id: topic.id,
    post_number: post.post_number,
    username: user.username,
    category_slug: cat.slug,
    title: topic.title,
    tags: topic.reload.tags.map(&:name),
    wiki: post.wiki
  })

when "reply"
  username = args.shift || fail_with("Usage: reply <username> <topic_id> [reply_to_post_number] [--wiki] [--file=path] < body")
  topic_id = args.shift || fail_with("Missing topic_id")
  reply_to = args.shift

  user = find_user!(username)
  topic = find_topic!(topic_id)
  body = read_input_body(flags)
  fail_with("Empty reply body") if body.strip.empty?

  opts = {
    topic_id: topic.id,
    raw: body.strip,
    skip_validations: true,
    skip_guardian: true
  }
  opts[:reply_to_post_number] = reply_to.to_i if reply_to && reply_to.to_i > 0

  post = PostCreator.create!(user, opts)
  post.update!(wiki: true) if flags[:wiki]

  puts JSON.generate({
    topic_id: topic.id,
    post_number: post.post_number,
    username: user.username,
    reply_to_post_number: opts[:reply_to_post_number],
    wiki: post.wiki
  })

when "make-wiki"
  topic_id = args.shift || fail_with("Usage: make-wiki <topic_id> <post_number>")
  post_number = args.shift || fail_with("Missing post_number")
  topic = find_topic!(topic_id)
  post = find_post!(topic, post_number)
  post.update!(wiki: true)
  puts JSON.generate({ ok: true, topic_id: topic.id, post_number: post.post_number, wiki: post.wiki })

when "edit-wiki"
  username = args.shift || fail_with("Usage: edit-wiki <username> <topic_id> <post_number> [edit_reason] [--file=path] < body")
  topic_id = args.shift || fail_with("Missing topic_id")
  post_number = args.shift || fail_with("Missing post_number")
  reason_arg = args.join(" ").strip

  user = find_user!(username)
  topic = find_topic!(topic_id)
  post = find_post!(topic, post_number)
  fail_with("Post ##{post_number} in Topic ##{topic.id} is not a wiki post (call make-wiki first)") unless post.wiki?

  body = read_input_body(flags)
  stdin_reason, body = extract_header_from_body(body, "REASON:")
  edit_reason = stdin_reason || (reason_arg.empty? ? "Collaborative wiki edit by @#{user.username}" : reason_arg)
  fail_with("Empty wiki body") if body.strip.empty?

  revisor = PostRevisor.new(post)
  success = revisor.revise!(
    user,
    { raw: body.strip, edit_reason: edit_reason },
    skip_validations: true,
    validate_post: false,
    force_new_version: true,
    bypass_rate_limiter: true
  )

  unless success
    fail_with("PostRevisor failed: #{post.errors.full_messages.join('; ')}")
  end

  post.reload
  puts JSON.generate({
    ok: true,
    topic_id: topic.id,
    post_number: post.post_number,
    edited_by: user.username,
    edit_reason: edit_reason,
    version: post.version,
    revisions_count: post.revisions.count
  })

when "like"
  username = args.shift || fail_with("Usage: like <username> <topic_id> <post_number>")
  topic_id = args.shift || fail_with("Missing topic_id")
  post_number = args.shift || fail_with("Missing post_number")

  user = find_user!(username)
  topic = find_topic!(topic_id)
  post = find_post!(topic, post_number)

  if post.user_id == user.id
    puts JSON.generate({ ok: true, skipped: "cannot_like_own_post", topic_id: topic.id, post_number: post.post_number })
  elsif PostAction.exists?(user_id: user.id, post_id: post.id, post_action_type_id: PostActionType.types[:like])
    puts JSON.generate({ ok: true, already_liked: true, topic_id: topic.id, post_number: post.post_number, likes: post.like_count })
  else
    PostActionCreator.like(user, post)
    puts JSON.generate({ ok: true, topic_id: topic.id, post_number: post.post_number, username: user.username, likes: post.reload.like_count })
  end

when "vote-poll"
  username = args.shift || fail_with("Usage: vote-poll <username> <topic_id> <post_number> <option_indices_csv> [poll_name]")
  topic_id = args.shift || fail_with("Missing topic_id")
  post_number = args.shift || fail_with("Missing post_number")
  indices_csv = args.shift || fail_with("Missing option_indices_csv (0-based, e.g. 0 or 0,2)")
  poll_name = args.shift

  user = find_user!(username)
  topic = find_topic!(topic_id)
  post = find_post!(topic, post_number)

  poll =
    if poll_name && !poll_name.empty?
      Poll.find_by(post_id: post.id, name: poll_name)
    else
      Poll.where(post_id: post.id).order(:id).first
    end
  fail_with("No poll found on Topic ##{topic.id} Post ##{post.post_number}") unless poll

  opts = poll.poll_options.order(:id).to_a
  indices = indices_csv.split(",").map(&:strip).reject(&:empty?).map(&:to_i).uniq
  fail_with("No valid option indices provided") if indices.empty?

  chosen = indices.map do |idx|
    opts[idx] || fail_with("Invalid option index #{idx} (poll has #{opts.size} options: 0..#{opts.size - 1})")
  end

  # Remove previous votes by this user on this poll if re-voting, or add idempotently
  chosen.each do |opt|
    PollVote.find_or_create_by!(poll_id: poll.id, poll_option_id: opt.id, user_id: user.id)
  end

  voters_count = PollVote.where(poll_id: poll.id).select(:user_id).distinct.count
  puts JSON.generate({
    ok: true,
    topic_id: topic.id,
    post_number: post.post_number,
    poll_name: poll.name,
    username: user.username,
    voted_indices: indices,
    total_voters: voters_count
  })

when "accept-policy"
  username = args.shift || fail_with("Usage: accept-policy <username> <topic_id> [post_number]")
  topic_id = args.shift || fail_with("Missing topic_id")
  post_number = (args.shift || "1").to_i

  user = find_user!(username)
  topic = find_topic!(topic_id)
  post = find_post!(topic, post_number)

  fail_with("Policy plugin not loaded") unless defined?(PostPolicy) && defined?(PolicyUser)
  pp = PostPolicy.find_by(post_id: post.id) || fail_with("No policy found on Topic ##{topic.id} Post ##{post.post_number}")

  pu = PolicyUser.find_or_initialize_by(post_policy_id: pp.id, user_id: user.id)
  pu.accepted_at ||= Time.zone.now
  pu.revoked_at = nil
  pu.version = pp.version
  pu.save!

  accepted_count = PolicyUser.where(post_policy_id: pp.id, revoked_at: nil).count
  puts JSON.generate({
    ok: true,
    topic_id: topic.id,
    post_number: post.post_number,
    username: user.username,
    accepted_count: accepted_count
  })

when "solve"
  username = args.shift || fail_with("Usage: solve <username> <topic_id> <post_number>")
  topic_id = args.shift || fail_with("Missing topic_id")
  post_number = args.shift || fail_with("Missing post_number")

  user = find_user!(username)
  topic = find_topic!(topic_id)
  post = find_post!(topic, post_number)

  fail_with("DiscourseSolved plugin not loaded") unless defined?(DiscourseSolved) && DiscourseSolved.respond_to?(:accept_answer!)
  DiscourseSolved.accept_answer!(post, user)
  puts JSON.generate({ ok: true, topic_id: topic.id, post_number: post.post_number, accepted_by: user.username })

when "assign"
  assignee_username = args.shift || fail_with("Usage: assign <assignee_username> <topic_id>")
  topic_id = args.shift || fail_with("Missing topic_id")

  assignee = find_user!(assignee_username)
  topic = find_topic!(topic_id)
  fail_with("Assigner not loaded") unless defined?(Assigner)

  res = Assigner.new(topic, admin_user).assign(assignee)
  if res[:success]
    puts JSON.generate({ ok: true, topic_id: topic.id, assigned_to: assignee.username })
  else
    fail_with("Assign failed: #{res.inspect}")
  end

when "rsvp-event"
  username = args.shift || fail_with("Usage: rsvp-event <username> <topic_id> [going|interested|not_going] [post_number]")
  topic_id = args.shift || fail_with("Missing topic_id")
  status_str = (args.shift || "going").downcase
  post_number = (args.shift || "1").to_i

  user = find_user!(username)
  topic = find_topic!(topic_id)
  post = find_post!(topic, post_number)

  event_cls =
    if defined?(DiscourseEvents::Events::Event)
      DiscourseEvents::Events::Event
    elsif defined?(DiscoursePostEvent::Event)
      DiscoursePostEvent::Event
    end
  invitee_cls =
    if defined?(DiscourseEvents::Events::Invitee)
      DiscourseEvents::Events::Invitee
    elsif defined?(DiscoursePostEvent::Invitee)
      DiscoursePostEvent::Invitee
    end
  fail_with("DiscourseEvents plugin not loaded") unless event_cls && invitee_cls
  event = event_cls.find_by(id: post.id) || fail_with("No event found on Topic ##{topic.id} Post ##{post.post_number}")

  valid_statuses = invitee_cls.statuses
  status_val = valid_statuses[status_str.to_sym] || fail_with("Invalid status '#{status_str}' (use: #{valid_statuses.keys.join(', ')})")

  invitee = invitee_cls.find_or_initialize_by(post_id: post.id, user_id: user.id)
  invitee.status = status_val
  invitee.save!

  puts JSON.generate({
    ok: true,
    topic_id: topic.id,
    post_number: post.post_number,
    username: user.username,
    status: status_str,
    total_rsvps: event.invitees.count
  })

when "set-avatar"
  username = args.shift || fail_with("Usage: set-avatar <username> <path_in_container>")
  path = args.shift || fail_with("Missing path_in_container")
  fail_with("File not found: #{path}") unless File.exist?(path)

  user = find_user!(username)
  upload = File.open(path, "rb") do |f|
    UploadCreator.new(f, File.basename(path), type: "avatar").create_for(user.id)
  end
  fail_with("Avatar upload failed: #{upload.errors.full_messages.join(', ')}") unless upload&.persisted?

  ua = user.user_avatar || user.create_user_avatar!
  ua.update!(custom_upload_id: upload.id)
  user.update!(uploaded_avatar_id: upload.id)

  puts JSON.generate({
    ok: true,
    username: user.username,
    upload_id: upload.id,
    short_url: upload.short_url,
    url: upload.url
  })

when "upload-image"
  username = args.shift || fail_with("Usage: upload-image <username> <path_in_container>")
  path = args.shift || fail_with("Missing path_in_container")
  fail_with("File not found: #{path}") unless File.exist?(path)

  user = find_user!(username)
  upload = File.open(path, "rb") do |f|
    UploadCreator.new(f, File.basename(path)).create_for(user.id)
  end
  fail_with("Image upload failed: #{upload.errors.full_messages.join(', ')}") unless upload&.persisted?

  puts JSON.generate({
    ok: true,
    username: user.username,
    filename: File.basename(path),
    upload_id: upload.id,
    short_url: upload.short_url,
    url: upload.url,
    width: upload.width,
    height: upload.height
  })

else
  fail_with("Unknown subcommand '#{cmd}'. Supported: list-topics, read-topic, create-topic, reply, make-wiki, edit-wiki, like, vote-poll, accept-policy, solve, assign, rsvp-event, set-avatar, upload-image")
end
