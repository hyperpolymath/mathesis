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
def deep_rstrip(o) = case o when String then o.rstrip when Hash then o.to_h { |k, v| [k, deep_rstrip(v)] } when Array then o.map { |v| deep_rstrip(v) } else o end
def nfn(txt) = (JSON.generate(deep_rstrip(YAML.safe_load(txt, aliases: true, permitted_classes: [Date,Time,Symbol]))) rescue nil)
