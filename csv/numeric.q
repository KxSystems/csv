// csv.numeric: Numbers written with thousands separators, currency symbols, percent signs or accounting negatives.
// A submodule of kx.csv, so that it can move to a module of its own. Load it with num:use`kx.csv.numeric.

([headFirst]):use`..util

// @private
// The shapes that a formatted number can have, as classes of characters: 9 for the digits, separators and the decimal point, $ for
// a currency symbol, and the signs, % and parentheses as themselves. Spaces are allowed around a number only.
shapes:{
  plain:(enlist"9";"$9";"9%";"$9%");
  signed:raze{(("+",x);("-",x))}each plain;
  / a sign before or after the currency symbol
  after:("$+9";"$-9";"$+9%";"$-9%");
  trailing:("9-";"$9-");
  enclosed:{"(",x,")"}each plain;
  core:plain,signed,after,trailing,enclosed;
  distinct raze{(x;" ",x;x," ";" ",x," ")}each core}[]

// @private
// The number of items of ids, a sorted list, equal to each of til n.
countOf:{[n:`j;ids:`J]
  starts:where differ ids;
  r:n#0;
  r[ids starts]:(1_starts,count ids)-starts;
  r}

// @kind function
// @fileoverview Numbers written with thousands separators, a currency symbol, a percent sign, or as an accounting negative, such as 1,234.56, $1,234, (12.5) or 5%, as floats. Null for a string that isn't one. A percent is not divided by 100.
// @param dec {char} The decimal separator, "." or ",". With "," the separators swap: 1.234,56.
// @param strings {string[]} The strings to convert. The checks run on the characters of all the strings at once.
// @return {float[]} The numbers.
// @see isFormatted
// @example toNumbers
// num.toNumbers[".";("$1,234.50";"(7)";"12%";"1,23")]
toNumbers:{[dec:`c;strings:` ]
  n:count strings;
  flat:raze strings;
  if[0=count flat;:n#0n];
  id:where count each strings;
  if[dec=",";swap:where flat in".,";flat[swap]:(",.")".,"?flat swap];
  minus:(strings like"(*)")|strings like"*-";
  / drop currency symbols, percent signs, parentheses and spaces; € and £ are 3 and 2 bytes
  drop:flat in"$%() ";
  starts:{[flat;id;s]p:ss[flat;s];p where(id p)=id p+count[s]-1};
  bytes:{[starts;s]raze starts[s]+\:til count s}[starts[flat;id]];
  drop[bytes"€"]:1b;
  drop[bytes"£"]:1b;
  / the decoration must have a shape of shapes: a currency symbol, a sign and a % in their places, parentheses around all of the number,
  / and spaces only before or after it. € and £ are one symbol, and runs of digits and of spaces count as one character.
  cls:flat;
  cls[where flat in".,",.Q.n]:"9";
  cls[where not cls in"9$%()+- "]:"?";
  cls[bytes"€"]:"~";
  cls[bytes"£"]:"~";
  cls[starts[flat;id;"€"]]:"$";
  cls[starts[flat;id;"£"]]:"$";
  kept:where not cls="~";
  cls@:kept;
  cid:id kept;
  dup:(cls in"9 ")&(cls=prev cls)&cid=prev cid;
  cls@:where not dup;
  cid@:where not dup;
  shape:(0,-1_sums countOf[n;cid])cut cls;
  body:flat where not drop;
  bid:id where not drop;
  len:countOf[n;bid];
  start:0,-1_sums len;
  / a leading sign, and a trailing minus
  lead:(len>0)&body[start]in"+-";
  minus|:lead&"-"=body start;
  trail:(len>lead)&"-"=body start+len-1;
  sign:(count body)#1b;
  sign[start where lead]:0b;
  sign[(start+len-1)where trail]:0b;
  body@:where sign;
  bid@:where sign;
  len-:lead+trail;
  start:0,-1_sums len;
  bad:(not shape in shapes)|(len=0)|0<countOf[n;bid where not body in".,",.Q.n];
  dots:where body=".";
  bad|:1<countOf[n;bid dots];
  pos:(til count body)-start bid;
  dot:len;
  dot[bid dots]:pos dots;
  / commas only before the dot, in groups of three after a first group of one to three digits
  commas:where body=",";
  cid:bid commas;
  cpos:pos commas;
  firsts:differ cid;
  lasts:1_(differ cid),1b;
  wrong:(cpos>dot cid)|(firsts&not cpos within 1 3)|((not firsts)&4<>deltas cpos)|lasts&4<>(dot cid)-cpos;
  bad|:0<countOf[n;cid where wrong];
  digits:where not body=",";
  vals:$[count digits;"F"$(0,-1_sums countOf[n;bid digits])cut body digits;n#0n];
  vals:?[minus;neg vals;vals];
  vals[where bad]:0n;
  vals}

// @kind function
// @fileoverview Whether all strings are numbers that toNumbers reads.
// @param dec {char} The decimal separator, "." or ",".
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are numbers.
// @see toNumbers
// @example isFormatted
// num.isFormatted[".";enlist"$5"]
isFormatted:{[dec:`c;strings:` ]headFirst[{[dec;x]all not null toNumbers[dec;x]}[dec];strings]}

export:([toNumbers;isFormatted])
