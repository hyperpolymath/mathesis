# Second replay: same as replay_g1.rb but with a stricter closed schema (closed `on` event names, closed step keys,
# steps must have exactly one of run/uses), |d|<=12, and normal form that rstrips every string (ignores final-newline noise).
load File.join(__dir__, 'replay_lib.rb')
EVENTS = %w[branch_protection_rule check_run check_suite create delete deployment deployment_status discussion discussion_comment fork gollum issue_comment issues label merge_group milestone page_build public pull_request pull_request_review pull_request_review_comment pull_request_target push registry_package release repository_dispatch schedule status watch workflow_call workflow_dispatch workflow_run]
STEPK = %w[name id if uses run with env shell working-directory continue-on-error timeout-minutes]
alias valid0? valid?
def valid?(txt)
  return false unless valid0?(txt)
  d = YAML.safe_load(txt, aliases: true, permitted_classes: [Date,Time,Symbol])
  on = d.key?('on') ? d['on'] : d[true]
  ok_on = case on when String then EVENTS.include?(on) when Array then on.all? { |e| EVENTS.include?(e.to_s) } when Hash then on.keys.all? { |e| EVENTS.include?(e.to_s) } else false end
  return false unless ok_on
  d['jobs'].all? { |_, j| j.key?('uses') || j['steps'].all? { |s| s.is_a?(Hash) && (s.keys.map(&:to_s) - STEPK).empty? && (s.key?('run') ^ s.key?('uses')) } }
rescue
  false
end
def search(xl, center)
  lo = [0, center - 12].max; hi = [xl.size - 1, center + 12].min
  found = Hash.new { |h, k| h[k] = [] }
  (lo..hi).each { |s| (1..6).each { |len| e = s + len - 1; break if e > hi
    (-12..12).each { |d| next if d == 0
      next if (s..e).any? { |i| !xl[i].strip.empty? && (xl[i][/\A */].size + d) < 0 }
      t = xl.dup; (s..e).each { |i| next if t[i].strip.empty?; t[i] = (' ' * (t[i][/\A */].size + d)) + t[i].lstrip }
      found[len * d.abs] << nfn(t.join) if valid?(t.join) } } }
  unless found.empty?; c = found.keys.min; return [:layout, c, found[c].uniq, found.values.flatten.uniq.size]; end
  dels = []; (lo..hi).each { |i| t = xl.dup; t.delete_at(i); dels << nfn(t.join) if valid?(t.join) }
  return [:delete, 1, dels.uniq, dels.uniq.size] unless dels.empty?
  [:none, nil, [], 0]
end
File.readlines(File.join(__dir__, 'idx.tsv')).each do |ln|
  i, repo, sha, f = ln.chomp.split("\t")
  x = File.read("/tmp/vcr/#{i}.x").scrub; y = File.read("/tmp/vcr/#{i}.y").scrub
  next if x.start_with?('MISSING') || y.start_with?('MISSING')
  vx = valid?(x); vy = valid?(y)
  r = { i: i, repo: repo, sha: sha, f: f, x_valid: vx, y_valid: vy }
  if !vx && vy
    g, cost, nfs, allv = search(x.lines, first_diff(x.lines, y.lines))
    r.merge!(grade: g, cost: cost, min_nfs: nfs.size, certain: nfs.size == 1, y_in_rep: nfs.include?(nfn(y)), any_valid_nfs: allv)
  end
  puts r.to_json; $stdout.flush
end
