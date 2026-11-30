# Verification replay (read-only) of the "certain repair" candidate on a random sample of G1 commits.
# x = parent blob, y = committed repair blob (fetched to /tmp/vcr/<i>.{x,y}, index in idx.tsv).
# Schema = the same closed-key workflow schema as ring5-novel-scripts/certain_repair_probe.rb.
# Search (radius-1, localized): one op = re-indent a contiguous run of 1..6 lines by delta d (|d|<=8)
# inside a window of +-12 lines around the first line the committed repair changed (a hint that favours
# the candidate); cost = lines*|d|. If no layout op validates, single-line deletions in the window.
require 'yaml'; require 'date'; require 'json'
TOP = %w[name run-name on true permissions env defaults concurrency jobs]
CALL = %w[name uses with secrets needs if permissions concurrency strategy]
STEPS = %w[name runs-on steps needs if permissions env defaults timeout-minutes strategy continue-on-error container services outputs concurrency environment]
SCOPES = %w[actions attestations checks contents deployments discussions id-token issues models packages pages pull-requests repository-projects security-events statuses]
def perms_ok?(p) = p.nil? || %w[read-all write-all].include?(p) || (p.is_a?(Hash) && p.all? { |k, v| SCOPES.include?(k.to_s) && %w[read write none].include?(v.to_s) })
def dupkeys?(node)
  return false unless node.respond_to?(:children) && node.children
  if node.is_a?(Psych::Nodes::Mapping)
    ks = node.children.each_slice(2).map { |k,_| k.respond_to?(:value) ? k.value : nil }.compact
    return true if ks.uniq.size != ks.size
  end
  node.children.any? { |c| dupkeys?(c) }
end
def valid?(txt)
  ast = YAML.parse(txt) rescue (return false)
  return false if ast.nil? || dupkeys?(ast)
  d = YAML.safe_load(txt, aliases: true, permitted_classes: [Date,Time,Symbol]) rescue (return false)
  return false unless d.is_a?(Hash) && d['jobs'].is_a?(Hash) && (d.key?('on') || d.key?(true))
  return false unless (d.keys.map(&:to_s) - TOP).empty? && perms_ok?(d['permissions'])
  d['jobs'].all? do |_, j|
    next false unless j.is_a?(Hash)
    next false unless perms_ok?(j['permissions'])
    if j.key?('uses') then (j.keys.map(&:to_s) - CALL).empty? else (j.keys.map(&:to_s) - STEPS).empty? && j['steps'].is_a?(Array) && j.key?('runs-on') end
  end
end
def parses?(txt) = (YAML.safe_load(txt, aliases: true, permitted_classes: [Date,Time,Symbol]).is_a?(Hash) rescue false)
def nf(txt) = (JSON.generate(YAML.safe_load(txt, aliases: true, permitted_classes: [Date,Time,Symbol])) rescue nil)
def sig(lines) = lines.map(&:strip).reject(&:empty?).reject { |l| l.start_with?('#') }
def subseq?(a, b) # a subsequence of b
  i = 0; b.each { |e| i += 1 if i < a.size && a[i] == e }; i == a.size
end
def first_diff(xl, yl)
  i = 0; i += 1 while i < xl.size && i < yl.size && xl[i] == yl[i]; i
end
def search(xl, center)
  lo = [0, center - 12].max; hi = [xl.size - 1, center + 12].min
  found = Hash.new { |h, k| h[k] = [] }
  (lo..hi).each do |s|
    (1..6).each do |len|
      e = s + len - 1; break if e > hi
      (-8..8).each do |d|
        next if d == 0
        next if (s..e).any? { |i| xl[i].strip.empty? ? false : (xl[i][/\A */].size + d) < 0 }
        t = xl.dup
        (s..e).each { |i| next if t[i].strip.empty?; t[i] = (' ' * (t[i][/\A */].size + d)) + t[i].lstrip }
        txt = t.join
        found[len * d.abs] << nf(txt) if valid?(txt)
      end
    end
  end
  unless found.empty?
    c = found.keys.min; return [:layout, c, found[c].uniq, found.values.flatten.uniq.size]
  end
  dels = []
  (lo..hi).each { |i| t = xl.dup; t.delete_at(i); dels << nf(t.join) if valid?(t.join) }
  return [:delete, 1, dels.uniq, dels.uniq.size] unless dels.empty?
  [:none, nil, [], 0]
end
rows = []
File.readlines(File.join(__dir__, 'idx.tsv')).each do |ln|
  i, repo, sha, f = ln.chomp.split("\t")
  x = File.read("/tmp/vcr/#{i}.x", encoding: 'UTF-8') rescue next
  y = File.read("/tmp/vcr/#{i}.y", encoding: 'UTF-8') rescue next
  next if x.start_with?('MISSING') || y.start_with?('MISSING')
  x = x.scrub; y = y.scrub
  xl = x.lines; yl = y.lines
  vx = valid?(x); vy = valid?(y); px = parses?(x)
  sx = sig(xl); sy = sig(yl)
  kind = if sx == sy then 'layout-only'
         elsif subseq?(sy, sx) then "deletion-only(#{sx.size - sy.size})"
         elsif subseq?(sx, sy) then "addition-only(#{sy.size - sx.size})"
         else 'other' end
  r = { i: i, repo: repo, sha: sha, f: f, x_valid: vx, x_parses: px, y_valid: vy, kind: kind }
  if !vx && vy
    g, cost, nfs, allv = search(xl, first_diff(xl, yl))
    ny = nf(y)
    r.merge!(grade: g, cost: cost, min_nfs: nfs.size, certain: nfs.size == 1, y_in_rep: nfs.include?(ny), any_valid_nfs: allv)
  end
  rows << r
  puts rows.last.to_json
  $stdout.flush
end
