load File.join(__dir__, 'replay_lib.rb')
load_strict = File.read(File.join(__dir__, 'replay_g1_strict.rb')).split("File.readlines(File.join(__dir__, 'idx.tsv'))").first.sub("load File.join(__dir__, 'replay_lib.rb')", '')
eval(load_strict)
i = ARGV[0]; x = File.read("/tmp/vcr/#{i}.x").scrub; y = File.read("/tmp/vcr/#{i}.y").scrub
xl = x.lines; c = first_diff(xl, y.lines); ops = []
lo=[0,c-12].max; hi=[xl.size-1,c+12].min
(lo..hi).each{|s| (1..6).each{|len| e=s+len-1; break if e>hi; (-12..12).each{|d| next if d==0
  next if (s..e).any?{|k| !xl[k].strip.empty? && xl[k][/\A */].size+d<0}
  t=xl.dup; (s..e).each{|k| next if t[k].strip.empty?; t[k]=(' '*(t[k][/\A */].size+d))+t[k].lstrip}
  ops << [len*d.abs, s+1, len, d] if valid?(t.join)}}}
m=ops.map(&:first).min; best=ops.select{|o| o[0]==m}; p best
s,len,d = best[0][1]-1, best[0][2], best[0][3]
(s-3..s+len+2).each{|k| next if k<0 || k>=xl.size; nl = (k>=s && k<s+len && !xl[k].strip.empty?) ? (' '*(xl[k][/\A */].size+d))+xl[k].lstrip : xl[k]; print "#{k+1}: #{nl}"}
