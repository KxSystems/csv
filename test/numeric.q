t:use`kx.test;

t.feature `kx.csv.numeric;
t.before[{num:: use`kx.csv.numeric}];
t.assertMatch[{num.toNumbers[".";("$1,234.50";"(7)";"12%";"1,23";"")]};1234.5 -7 12 0n 0n;([name:"formatted numbers"])];
t.assertMatch[{num.toNumbers[",";enlist"1.234,56"]};enlist 1234.56;([name:"decimal comma"])];
t.assertMatch[{(num.isFormatted[".";enlist"$5"];num.isFormatted[".";enlist"xy"])};10b;([name:"text is not a formatted number"])];
t.assertMatch[{num.toNumbers[".";("-5";"+5";"5-";"$-5";"-$5";"($1,234.50)";"(5%)";" 5 ";"€5";"£1.5%";"55")]};-5 5 -5 -5 -5 -1234.5 -5 5 5 1.5 55f;([name:"decoration in its places"])];
t.assertMatch[{num.toNumbers[".";("1$2";"12)";"(12";"1 2";"1%%";"$1$2";"12%3";"$$5";"%5";"5%-";"(5)-";"-(5)";"$(5)";"(-5)";"--5";"5--";"$$";"%%";"()";"5 %";"$ 5";"5€5";"1(2)")]};23#0n;([name:"decoration in the wrong places is not a number"])];
t.assertMatch[{num.isFormatted[".";("$5";"1$2")]};0b;([name:"one malformed value in the sample is enough"])];
t.assertMatch[{num.toNumbers[",";("1.234,56";"€1.234,5";"1,2,3")]};1234.56 1234.5 0n;([name:"decimal comma with decoration, and groups that are wrong"])];
t.assertError[{num.toNumbers["x";enlist"5"]};"type";([name:"typed: the decimal separator is a char atom"])]
