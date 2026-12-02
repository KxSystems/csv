t:use`kx.test;

t.feature `kx.csv.util;
t.before[{ut:: use`kx.csv.util}];
t.assertMatch[{ut.trims("  a";" b";"c ";"")};(enlist"a";enlist"b";enlist"c";"");([name:"trim of the padded strings only"])];
t.assertMatch[{ut.trimSyms`$("  a";"";" b ")};`a``b;([name:"trim of symbols keeps the null symbols"])];
t.assertMatch[{ut.distinctly[1b;{2*x};1 1 2]~ut.distinctly[0b;{2*x};1 1 2]};1b;([name:"the same result once per distinct value or not"])];
t.assertMatch[{(ut.headFirst[{all x>0};til 5];ut.headFirst[{all x>0};1+til 5])};01b;([name:"a check on the first strings, then all"])]
