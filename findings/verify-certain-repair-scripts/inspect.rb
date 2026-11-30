# Print the minimal-cost repair ops for one replay index (read-only).
load File.join(__dir__, 'replay_lib.rb')
i = ARGV[0]; x = File.read("/tmp/vcr/#{i}.x").scrub; y = File.read("/tmp/vcr/#{i}.y").scrub
xl = x.lines; c = first_diff(xl, y.lines)
ops = []
lo=[0,c-12].max; hi=[xl.size-1,c+12].min
(lo..hi).each{|s| (1..6).each{|len| e=s+len-1; break if e>hi; (-8..8).each{|d| next if d==0
  next if (s..e).any?{|k| !xl[k].strip.empty? && xl[k][/\A */].size+d<0}
  t=xl.dup; (s..e).each{|k| next if t[k].strip.empty?; t[k]=(' '*(t[k][/\A */].size+d))+t[k].lstrip}
  ops << [len*d.abs, s+1, len, d, nfn(t.join)==nfn(y)] if valid?(t.join)}}}
m = ops.map(&:first).min
ops.sort.first(8).each{|o| p o}
puts "min cost #{m}; at min: #{ops.select{|o| o[0]==m}.inspect}; any op reproducing y: #{ops.select{|o| o[4]}.first(3).inspect}"
