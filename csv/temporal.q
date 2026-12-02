// csv.temporal: Dates and times written in formats that 0: does not read: Unix epochs, ISO 8601 timestamps with a time zone, dates with the year last, 12-hour times and date-times.
// A submodule of kx.csv, so that it can move to a module of its own. Load it with tmp:use`kx.csv.temporal.

([headFirst;distinctly;trims;dict]):use`..util

// @private
// Nanoseconds since 1970 of Unix epoch strings of 10, 13, 16 or 19 digits (seconds to nanoseconds), null for any other width.
epochNs:{[strings:` ]("J"$strings)*(10 13 16 19!1000000000 1000000 1000 1)count each strings}

// @kind function
// @fileoverview Unix epochs as timestamps. The strings have 10, 13, 16 or 19 digits, for seconds, milliseconds, microseconds or nanoseconds. Null for any other width.
// @param strings {string[]} The epochs.
// @return {timestamp[]} The timestamps.
// @see isEpoch
// @example toEpoch
// tmp.toEpoch enlist"1705311000"
toEpoch:{[strings:` ]"p"$epochNs[strings]-946684800000000000}

// @kind function
// @fileoverview Whether all strings are Unix epochs between the years 2000 and 2100.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are epochs.
// @see toEpoch
// @example isEpoch
// tmp.isEpoch enlist"1705311000"
isEpoch:{[strings:` ]headFirst[{all epochNs[x]within 946684800000000000 4102444800000000000};strings]}

// @kind function
// @fileoverview ISO 8601 timestamps that end in Z or a UTC offset, such as +05:30 or -0500, as UTC timestamps. An offset has minutes 00 to 59 and is at most 14:00 either way. Null for a string that isn't one.
// @param strings {string[]} The timestamps.
// @return {timestamp[]} The timestamps in UTC.
// @see isZoned
// @example toUtcs
// tmp.toUtcs("2024-01-15T09:30:00+05:30";"2024-01-15T09:30:00")
toUtcs:{[strings:` ]
  ok:strings like"[12][0-9][0-9][0-9]-[01][0-9]-[0-3][0-9][T ]*";
  z:strings like"*Z";
  colon:(not z)&strings like"*[+-][0-9][0-9]:[0-9][0-9]";
  plain:(not z|colon)&strings like"*[+-][0-9][0-9][0-9][0-9]";
  drop:z+(6*colon)+5*plain;
  zoned:where colon|plain;
  tail:neg[drop zoned]#'strings zoned;
  minutes:(60*"J"$2#'1_'tail)+"J"$-2#'tail;
  / an offset has minutes 00 to 59, and is at most 14:00 either way
  valid:(("J"$-2#'tail)<60)&840>=minutes;
  offset:(count strings)#0D;
  offset[zoned]:"n"$(1 -1"-"=first each tail)*60000000000*minutes;
  r:("P"$neg[drop]_'strings)-offset;
  r[where not ok&z|colon|plain]:0Np;
  r[zoned where not valid]:0Np;
  r}

// @kind function
// @fileoverview Whether all strings are ISO 8601 timestamps with a time zone.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are timestamps with a zone.
// @see toUtcs
// @example isZoned
// tmp.isZoned enlist"2024-01-15T09:30:00Z"
isZoned:{[strings:` ]headFirst[{all not null toUtcs x};strings]}

// @private
// Two digits, zero padded.
pad2:{[x:`C];-2#"0",x}

// @kind function
// @fileoverview A date with the year last, such as 1/15/2024 or 15.01.2024, read in the day and month order given, or with the year first as 2024/01/15. Null when the string isn't one.
// @param order {symbol} `mdy or `dmy.
// @param str {string} The date.
// @return {date} The date.
// @see areDates
// @example toDate
// tmp.toDate[`mdy;"1/15/2024"]
toDate:{[order:`s;str:`C]
  parts:"."vs @[str;where str in"/-";:;"."];
  if[(3<>count parts)|not all{(0<count x)&all x in .Q.n}each parts;:0Nd];
  if[4=count parts 0;:"D"$"."sv(parts 0;pad2 parts 1;pad2 parts 2)];
  if[4<>count parts 2;:0Nd];
  (month;day):$[order=`mdy;parts 0 1;parts 1 0];
  $[(2<count month)|2<count day;0Nd;"D"$"."sv(parts 2;pad2 month;pad2 day)]}

// @kind function
// @fileoverview Whether all strings are dates that toDate reads in the given order.
// @param order {symbol} `mdy or `dmy.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are dates.
// @see toDate
// @example areDates
// tmp.areDates[`dmy;enlist"15.01.2024"]
areDates:{[order:`s;strings:` ]headFirst[{[order;x]all not null toDate[order]each x}[order];strings]}

// @kind function
// @fileoverview A 12-hour time such as 9:30:00 AM or 01:15 pm as a time. Null when the string isn't one.
// @param str {string} The time.
// @return {time} The time.
// @see areTimes12
// @example toTime12
// tmp.toTime12"9:30:00 AM"
toTime12:{[str:`C]
  suffix:upper -2#str;
  body:trim -2_str;
  hour:"J"$first":"vs body;
  if[not(suffix in("AM";"PM"))&(":"in body)&hour within 1 12;:0Nt];
  "T"$(pad2 string(hour mod 12)+12*suffix~"PM"),(body?":")_body}

// @kind function
// @fileoverview Whether all strings are 12-hour times.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are times.
// @see toTime12
// @example areTimes12
// tmp.areTimes12 enlist"9:30:00 AM"
areTimes12:{[strings:` ]headFirst[{all not null toTime12 each x};strings]}

// @kind function
// @fileoverview Dates followed by a time, such as 1/15/2024 9:30:00 AM or 15.01.2024 14:45:30.5, as timestamps. Null for a string that isn't one. The dates convert once per distinct value, and the 12-hour times when byDistinct is set.
// @param order {symbol} `mdy or `dmy.
// @param byDistinct {boolean} 1b to convert the 12-hour times once per distinct value, with .Q.fu.
// @param strings {string[]} The date-times.
// @return {timestamp[]} The timestamps.
// @see areDateTimes
// @example toDateTimes
// tmp.toDateTimes[`mdy;0b;enlist"1/15/2024 9:30:00 AM"]
toDateTimes:{[order:`s;byDistinct:`b;strings:` ]
  space:strings?\:" ";
  rest:trims(space+1)_'strings;
  date:.Q.fu[toDate[order]each;space#'strings];
  half:(upper -2#'rest)in("AM";"PM");
  time:"T"$rest;
  time[where half]:distinctly[byDistinct;toTime12 each;rest where half];
  r:("p"$date)+"n"$time;
  r[where(space=count each strings)|(not rest like"*:*")|null[date]|null time]:0Np;
  r}

// @kind function
// @fileoverview Whether all strings are dates followed by a time.
// @param order {symbol} `mdy or `dmy.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are date-times.
// @see toDateTimes
// @example areDateTimes
// tmp.areDateTimes[`mdy;enlist"1/15/2024 9:30:00 AM"]
areDateTimes:{[order:`s;strings:` ]headFirst[{[order;x]all not null toDateTimes[order;0b;x]}[order];strings]}

// @private
// The codes of a format, a subset of those of the strptime of C, and the most characters of the value that each reads.
// A numeric code reads 1 to its width in digits, except %Y, %y and %p, which need all of them. %f reads 1 to 9.
codeWidths:"YymdHIMSfpbB"!4 2 2 2 2 2 2 2 9 2 3 0

// @private
// The month abbreviations that %b reads, in any case. %B reads full names by their first three letters.
months:`jan`feb`mar`apr`may`jun`jul`aug`sep`oct`nov`dec

// @private
// The pieces of a format: a list of (kind;char). The kind is `lit for a character that must be in the value, and the char is
// that character. Otherwise the kind is the code, such as `Y for %Y, and the char is the code.
formatPieces:{[fmt:`C]
  out:();
  i:0;
  while[i<count fmt;
    c:fmt i;
    $[c<>"%";
      [out,:enlist(`lit;c);i+:1];
      [if[(i+1)=count fmt;'"csv: a format can't end with %"];
        d:fmt i+1;
        if[not d in"%",key codeWidths;'"csv: unknown format code %",d];
        out,:enlist$[d="%";(`lit;"%");(`$enlist d;d)];
        i+:2]]];
  out}

// @private
// The pieces of a format, rejecting a format that can't give a date or a time.
checkFormat:{[fmt:`C]
  pieces:formatPieces fmt;
  codes:pieces[;0]except`lit;
  bad:{[fmt;why]'"csv: the format \"",fmt,"\" ",why}[fmt];
  if[0=count codes;bad"has no date or time code"];
  if[count[codes]<>count distinct codes;bad"has a code twice"];
  date:any codes in`Y`y`m`d`b`B;
  if[date&not any codes in`Y`y;bad"has no year (%Y or %y)"];
  if[date&not any codes in`m`b`B;bad"has no month (%m, %b or %B)"];
  if[(`Y in codes)&`y in codes;bad"has %Y and %y"];
  if[(`m in codes)&any codes in`b`B;bad"has %m and a month name"];
  if[(`b in codes)&`B in codes;bad"has %b and %B"];
  time:any codes in`H`I`M`S`f`p;
  if[time&not any codes in`H`I;bad"has no hour (%H or %I)"];
  if[(`H in codes)&`I in codes;bad"has %H and %I"];
  if[(`I in codes)&not`p in codes;bad"has %I but no %p for AM or PM"];
  if[(`p in codes)&not`I in codes;bad"has %p but no %I"];
  if[(`f in codes)&not`S in codes;bad"has %f but no seconds (%S)"];
  pieces}

// @kind function
// @fileoverview The type char that toFormat gives for a format: D for a date, P for a date and a time, T for a time of day, and N, a timespan, for a time of day with a fraction (%f).
// @param fmt {string} The format, with the codes %Y %y %m %d %b %B %H %I %M %S %f %p and %%.
// @return {char} The type.
// @see toFormat
// @example formatType
// tmp.formatType"%d-%b-%Y"
formatType:{[fmt:`C]kindType checkFormat[fmt][;0]}

// @private
// The type that a format with these codes gives.
kindType:{[codes:`S]
  date:any codes in`Y`y;
  time:any codes in`H`I;
  $[date&time;"P";date;"D";`f in codes;"N";"T"]}

// @private
// The width of the value of a piece when it is as wide as it can be: %f takes what is left, and %B has no width.
pieceWidth:{[kind:`s]$[kind=`lit;1;kind=`f;0;codeWidths first string kind]}

// @private
// The values of the codes in strings of the same length, as one long vector for each piece, null where a string doesn't fit the
// format. The values have all the digits of each code, so the positions are the same for every string, and they are read by
// column. An empty list means that the strings can't all fit, for example with %B or with 1-digit days.
fastParts:{[kinds;chars;strings]
  if[`B in kinds;:()];
  n:count first strings;
  width:pieceWidth each kinds;
  rest:n-sum width;
  hasFraction:`f in kinds;
  if[hasFraction;if[not rest within 1 9;:()];width[kinds?`f]:rest];
  if[(not hasFraction)&rest<>0;:()];
  starts:sums 0,-1_width;
  ok:(count strings)#1b;
  / one vector for each position of the strings
  byPos:flip strings;
  vals:();
  i:0;
  while[i<count kinds;
    k:kinds i;
    at:starts[i]+til width i;
    $[k=`lit;[ok&:byPos[starts i]=chars i;vals,:enlist(count strings)#0N];
      k=`b;[v:1+months?`$lower flip byPos at;ok&:v<13;vals,:enlist v];
      k=`p;[v:("am";"pm")?lower flip byPos at;ok&:v<2;vals,:enlist v];
      [digits:("j"$byPos at)-48;
        ok&:(min digits)>=0;
        ok&:(max digits)<=9;
        v:10 sv digits;
        vals,:enlist$[k=`f;v*"j"$10 xexp 9-width i;v]]];
    i+:1];
  @[;where not ok;:;0N]each vals}

// @private
// The number of digits at pos of str, up to maxw.
digitRun:{[str;pos;maxw]
  w:0;
  while[(w<maxw)&((pos+w)<count str)&str[pos+w]in .Q.n;w+:1];
  w}

// @private
// The values of the codes in one string, for each piece, all null when the string doesn't fit the format.
parseOne:{[kinds;chars;str]
  nulls:count[kinds]#0N;
  vals:nulls;
  pos:0;
  i:0;
  while[i<count kinds;
    k:kinds i;
    $[k=`lit;
      [if[not(pos<count str)&str[pos]=chars i;:nulls];pos+:1];
      k in`b`B;
      [w:$[k=`b;3;0];
        if[k=`B;while[((pos+w)<count str)&str[pos+w]in .Q.a,.Q.A;w+:1]];
        v:1+months?`$lower 3 sublist pos _ str;
        if[(w<3)|v=13;:nulls];
        vals[i]:v;pos+:w];
      k=`p;
      [v:("am";"pm")?lower 2 sublist pos _ str;
        if[(v=2)|(pos+2)>count str;:nulls];
        vals[i]:v;pos+:2];
      [maxw:codeWidths chars i;
        w:digitRun[str;pos;maxw];
        if[(w=0)|(k in`Y`y)&w<maxw;:nulls];
        v:"J"$str pos+til w;
        vals[i]:$[k=`f;v*"j"$10 xexp 9-w;v];
        pos+:w]];
    i+:1];
  $[pos<>count str;nulls;vals]}

// @private
// The values of the codes in strings, for each piece, one string at a time.
slowParts:{[kinds;chars;strings]flip parseOne[kinds;chars]each strings}

// @private
// The long vector v with the values outside lo to hi made null.
inRange:{[v;lo;hi]@[v;where not v within lo,hi;:;0N]}

// @private
// The dates, times or timestamps of the values of the codes, as formatType says.
combine:{[kinds;vals]
  at:{[kinds;vals;k]vals kinds?k}[kinds;vals];
  n:count first vals;
  date:any kinds in`Y`y;
  time:any kinds in`H`I;
  y:$[`Y in kinds;at`Y;`y in kinds;[v:at`y;?[70>v;2000+v;1900+v]];n#0N];
  mo:inRange[$[`m in kinds;at`m;`b in kinds;at`b;`B in kinds;at`B;n#1];1;12];
  d:$[`d in kinds;at`d;n#1];
  dt:"d"$"m"$(12*y-2000)+mo-1;
  dt:dt+d-1;
  / a day that the month doesn't have moved the date to the next month
  dt:@[dt;where not d=`dd$dt;:;0Nd];
  h:$[`H in kinds;inRange[at`H;0;23];`I in kinds;(inRange[at`I;1;12]mod 12)+12*at`p;n#0];
  ns:(h*3600000000000)+(60000000000*inRange[$[`M in kinds;at`M;n#0];0;59])+(1000000000*inRange[$[`S in kinds;at`S;n#0];0;59])+$[`f in kinds;at`f;n#0];
  $[date&time;"p"$dt+"n"$ns;date;dt;`f in kinds;"n"$ns;"t"$"n"$ns]}

// @kind function
// @fileoverview The strings as dates, times or timestamps by a format. The type is formatType of the format, and null for an empty string or one that doesn't fit the format. A month name is read in any case.
// @param fmt {string} The format, with the codes %Y (4-digit year), %y (2-digit year, 70 to 99 are 19yy), %m (month), %d (day), %b (month abbreviation), %B (month name), %H (hour 0 to 23), %I (hour 1 to 12, with %p for AM or PM), %M, %S, %f (fraction of the second, up to 9 digits), %p and %% for a percent sign. Any other character must be in the string as it is.
// @param strings {string[]} The values.
// @return {date[]|timestamp[]|time[]|timespan[]} One value for each string.
// @see formatType
// @example toFormat
// tmp.toFormat["%d-%b-%Y %H:%M";("15-Jan-2024 09:30";"x")]
toFormat:{[fmt:`C;strings:` ]
  pieces:checkFormat fmt;
  kinds:pieces[;0];
  chars:pieces[;1];
  nulls:(count strings)#$[(t:kindType kinds)="D";0Nd;t="P";0Np;t="N";0Nn;0Nt];
  idx:where 0<count each strings;
  if[0=count idx;:nulls];
  text:strings idx;
  vals:$[1=count distinct count each text;fastParts[kinds;chars;text];()];
  if[0=count vals;vals:slowParts[kinds;chars;text]];
  @[nulls;idx;:;combine[kinds;vals]]}

// The options of this submodule, which init.q adds to the defaults of read.
// @desc  formats {dict} Column name to the format of its dates or times, such as `d`t!("%d-%b-%Y";"%H.%M"). See toFormat.
defaults:([formats:(`$())!()])

// @kind function
// @fileoverview Rejects option values that can't work, for the options in defaults.
// @param opts {dict} The options.
// @return {dict} The options, when they are all right. Signals an error otherwise.
// @example check
// (use`kx.csv.temporal)[`check]([formats:(enlist`d)!enlist"%d-%b-%Y"])
check:{[opts:dict]
  f:opts`formats;
  if[not(99h=type f)&(11h=abs type key f)&all 10h=type each value f;
    '"csv: formats must be a dictionary of column name to format string"];
  checkFormat each value f;
  opts}

// @kind data
// @fileoverview The extension for the csv module to register: the formats option. It has no rule set, as the basic rules use the formats.
extension:([name:`;defaults;check])

export:([defaults;check;extension;toFormat;formatType;toEpoch;isEpoch;toUtcs;isZoned;toDate;areDates;toTime12;areTimes12;toDateTimes;areDateTimes])
