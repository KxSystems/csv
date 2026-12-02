// csv.financial: Capital markets formats: bond prices in 32nds, the instrument identifiers ISIN, CUSIP, SEDOL, FIGI and LEI, and OCC option symbols and futures codes, and the rule set that reads them.
// A submodule of kx.csv, so that it can move to a module of its own. Load it with fin:use`kx.csv.financial.

([headFirst;table;dict;distinctly]):use`..util

// @kind function
// @fileoverview A bond price in 32nds such as 99-16, 99-16+ or 99-162 as a decimal price. A third digit counts eighths of a 32nd and + is a half. Null when the string isn't one.
// @param str {string} The price.
// @return {float} The decimal price.
// @see isBond32
// @example toBond32
// fin.toBond32"99-16+"
toBond32:{[str:`C]
  dash:str?"-";
  whole:dash#str;
  tail:(dash+1)_str;
  if[not(0<count whole)&(count tail)within 2 3;:0n];
  if[not(all whole in .Q.n)&all(2#tail)in .Q.n;:0n];
  if[31<ticks:"J"$2#tail;:0n];
  if[not(2=count tail)|(tail 2)in"+01234567";:0n];
  frac:$[2=count tail;0f;"+"=tail 2;.5;.125*"J"$1#2_tail];
  ("F"$whole)+(ticks+frac)%32}

// @kind function
// @fileoverview Whether all strings are bond prices in 32nds.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are prices.
// @see toBond32
// @example isBond32
// fin.isBond32("99-16";"100-08+")
isBond32:{[strings:` ]headFirst[{all not null toBond32 each x};strings]}

// @private
// Luhn check of a list of digits that ends with the check digit.
luhn:{[digits:`J]
  weighted:reverse[digits]*(count digits)#1 2;
  0=sum[(weighted div 10)+weighted mod 10]mod 10}

// @kind function
// @fileoverview Whether a string is an ISIN such as US0378331005: 2 letters, 9 letters or digits and a Luhn check digit.
// @param str {string} The string to check.
// @return {boolean} 1b when it is an ISIN.
// @see areIsin
// @example isIsin
// fin.isIsin"US0378331005"
isIsin:{[str:`C]
  if[not(12=count str)&(all str in .Q.n,.Q.A)&(all 2#str in .Q.A)&(last str)in .Q.n;:0b];
  luhn .Q.n?raze string(.Q.n,.Q.A)?str}

// @kind function
// @fileoverview Whether a string is a CUSIP such as 037833100: 8 letters or digits (also * @ #) and a check digit.
// @param str {string} The string to check.
// @return {boolean} 1b when it is a CUSIP.
// @see areCusip
// @example isCusip
// fin.isCusip"037833100"
isCusip:{[str:`C]
  chars:.Q.n,.Q.A,"*@#";
  if[not(9=count str)&(all str in chars)&(last str)in .Q.n;:0b];
  weighted:(chars?8#str)*8#1 2;
  (.Q.n?last str)=(10-sum[(weighted div 10)+weighted mod 10]mod 10)mod 10}

// @kind function
// @fileoverview Whether a string is a SEDOL such as 0263494: 6 letters (no vowels) or digits and a check digit.
// @param str {string} The string to check.
// @return {boolean} 1b when it is a SEDOL.
// @see areSedol
// @example isSedol
// fin.isSedol"0263494"
isSedol:{[str:`C]
  if[not(7=count str)&(all str in .Q.n,.Q.A)&(not any str in"AEIOU")&(last str)in .Q.n;:0b];
  (.Q.n?last str)=(10-(sum 1 3 1 7 3 9*6#(.Q.n,.Q.A)?str)mod 10)mod 10}

// @kind function
// @fileoverview Whether a string is a FIGI such as BBG000BLNNH6: 12 letters (no vowels) or digits, G in the third place, and a check digit.
// @param str {string} The string to check.
// @return {boolean} 1b when it is a FIGI.
// @see areFigi
// @example isFigi
// fin.isFigi"BBG000BLNNH6"
isFigi:{[str:`C]
  if[not(12=count str)&(all str in .Q.n,.Q.A)&(not any str in"AEIOU")&(str[2]="G")&(last str)in .Q.n;:0b];
  weighted:@[(.Q.n,.Q.A)?11#str;1 3 5 7 9;{2*x}];
  (.Q.n?last str)=(10-sum[(weighted div 10)+weighted mod 10]mod 10)mod 10}

// @kind function
// @fileoverview Whether a string is an LEI such as HWUPKR0MPOU8FGXBT394: 18 letters or digits and 2 check digits, ISO 7064 mod 97-10.
// @param str {string} The string to check.
// @return {boolean} 1b when it is an LEI.
// @see areLei
// @example isLei
// fin.isLei"HWUPKR0MPOU8FGXBT394"
isLei:{[str:`C]
  if[not(20=count str)&(all str in .Q.n,.Q.A)&all(-2#str)in .Q.n;:0b];
  1=(0){((10*x)+y)mod 97}/.Q.n?raze string(.Q.n,.Q.A)?str}

// @kind function
// @fileoverview Whether all strings are ISINs.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are ISINs.
// @see isIsin
// @example areIsin
// fin.areIsin enlist"US0378331005"
areIsin:{[strings:` ]headFirst[{all isIsin each x};strings]}

// @kind function
// @fileoverview Whether all strings are CUSIPs.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are CUSIPs.
// @see isCusip
// @example areCusip
// fin.areCusip enlist"037833100"
areCusip:{[strings:` ]headFirst[{all isCusip each x};strings]}

// @kind function
// @fileoverview Whether all strings are SEDOLs.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are SEDOLs.
// @see isSedol
// @example areSedol
// fin.areSedol enlist"0263494"
areSedol:{[strings:` ]headFirst[{all isSedol each x};strings]}

// @kind function
// @fileoverview Whether all strings are FIGIs.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are FIGIs.
// @see isFigi
// @example areFigi
// fin.areFigi enlist"BBG000BLNNH6"
areFigi:{[strings:` ]headFirst[{all isFigi each x};strings]}

// @kind function
// @fileoverview Whether all strings are LEIs.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are LEIs.
// @see isLei
// @example areLei
// fin.areLei enlist"HWUPKR0MPOU8FGXBT394"
areLei:{[strings:` ]headFirst[{all isLei each x};strings]}

// @private
// The expiry date of an OCC option symbol, from its yymmdd. Null for a date that isn't in the calendar, as 240230.
occExpiry:{[str:`C]
  ymd:6#(count[str]-15)_str;
  "D"$"20",(2#ymd),".",(2#2_ymd),".",4_ymd}

// @private
// Whether str is an OCC option symbol: a root of 1 to 6 capitals, digits, spaces or points, with a letter or digit in it, then yymmdd
// (a date in the calendar), C or P, and the strike times 1000 in 8 digits. The root may be padded with spaces to 6 characters.
isOcc:{[str:`C]
  if[not(count str)within 16 21;:0b];
  if[not str like"*[0-9][0-9][01][0-9][0-3][0-9][CP][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]";:0b];
  root:-15_str;
  (all root in .Q.A,.Q.n," .")&(any root in .Q.A,.Q.n)&not null occExpiry str}

// @kind function
// @fileoverview Whether all strings are OCC option symbols such as AAPL  240119C00150000: the root, yymmdd (a date in the calendar), C or P, and the strike times 1000 in 8 digits.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are option symbols.
// @see decodeOcc
// @example areOcc
// fin.areOcc enlist"AAPL  240119C00150000"
areOcc:{[strings:` ]
  headFirst[{all isOcc each x};strings]}

// @kind function
// @fileoverview An OCC option symbol such as AAPL  240119C00150000 as its root, expiry, put or call, and strike. Nulls when the string isn't one, or its date isn't in the calendar.
// @param str {string} The option symbol.
// @return {list} The root (symbol), expiry (date), "C" or "P" (char) and strike (float).
// @see areOcc
// @example decodeOcc
// fin.decodeOcc"AAPL  240119C00150000"
decodeOcc:{[str:`C]
  str:trim str;
  n:count str;
  if[not isOcc str;:(`;0Nd;" ";0n)];
  (`$trim(n-15)#str;occExpiry str;str n-9;("J"$-8#str)%1000f)}

// @kind function
// @fileoverview A futures code such as ESZ4 or ESH25 as its root and expiry month. Nulls when the string isn't one.
// @param ref {long} The first year that a 1-digit year can mean: with 2024, ESZ4 is December 2024 and ESZ3 is December 2033.
// @param str {string} The futures code.
// @return {list} The root (symbol) and expiry (month).
// @example decodeFuture
// fin.decodeFuture[2024;"ESZ4"]
decodeFuture:{[ref:`j;str:`C]
  str:trim str;
  n:count str;
  months:"FGHJKMNQUVXZ";
  size:$[(n>3)&(all(-2#str)in .Q.n)&str[n-3]in months;2;(n>2)&((last str)in .Q.n)&str[n-2]in months;1;0];
  if[0=size;:(`;0Nm)];
  year:$[2=size;2000+"J"$-2#str;ref+(("J"$-1#str)-ref)mod 10];
  (`$(n-size+1)#str;"m"$(12*year-2000)+months?str n-size+1)}

// @private
// Rule set financial, number phase: bond prices.
financialNumberRules:{[schema:table;opts:dict]
  bond:isBond32;
  / 180: bond price in 32nds such as 99-16+, as decimal price
  update qtype:"F",(rules:rules,'180),uncertain:1b from schema
    where qtype="n",maxDots=0,maxWidth within 4 8,bond peach dvals}

// @private
// Rule set financial, text phase: instrument identifiers.
financialTextRules:{[schema:table;opts:dict]
  isin:areIsin;
  cusip:areCusip;
  occ:areOcc;
  sedol:areSedol;
  figi:areFigi;
  lei:areLei;
  / 680-685: ISIN, CUSIP, OCC option symbol, SEDOL, FIGI and LEI, loaded as symbols whatever their number of distinct values
  schema:update qtype:"S",(rules:rules,'680),uncertain:0b from schema where qtype="?",maxWidth=12,isin peach dvals;
  schema:update qtype:"S",(rules:rules,'681),uncertain:0b from schema where qtype="?",maxWidth=9,cusip peach dvals;
  schema:update qtype:"S",(rules:rules,'682),uncertain:0b from schema where qtype="?",maxWidth within 16 21,occ peach dvals;
  schema:update qtype:"S",(rules:rules,'683),uncertain:0b from schema where qtype="?",maxWidth=7,sedol peach dvals;
  schema:update qtype:"S",(rules:rules,'684),uncertain:0b from schema where qtype="?",maxWidth=12,figi peach dvals;
  update qtype:"S",(rules:rules,'685),uncertain:0b from schema where qtype="?",maxWidth=20,lei peach dvals}

// @desc  expand {dict} Column name to `occ or `futures, to split option symbols such as AAPL  240119C00150000 or futures codes such as ESZ4 into root, expiry, put or call and strike columns.
// @desc  refYear {long} For `futures codes with a 1-digit year, the first year that code can mean. Null is the current year.
// @example defaults
// (use`kx.csv.financial)`defaults
defaults:([
  expand:(`$())!`$();    / column!`occ or `futures: split option symbols and futures codes into columns
  refYear:0N])           / first year that a futures code with a 1-digit year can mean (null: this year)

// @kind function
// @fileoverview Rejects option values that can't work, for the options in defaults.
// @param opts {dict} The options.
// @return {dict} The options, when they are all right. Signals an error otherwise.
// @example check
// (use`kx.csv.financial)[`check]([refYear:2024])
check:{[opts:dict]
  if[not(99h=type opts`expand)&all(value opts`expand)in`occ`futures;'"csv: expand must be a dictionary of column name to `occ or `futures"];
  if[not -7h=type opts`refYear;'"csv: refYear must be a long"];
  opts}

// @private
// The names of the columns that expand adds for column col: its name followed by Root, Expiry, and for an OCC symbol PutCall and Strike.
expandNames:{[col:`s;kind:`s]`$string[col],/:$[kind=`occ;4;2]#("Root";"Expiry";"PutCall";"Strike")}

// @private
// Add the columns that decode column col, an OCC option symbol (kind `occ) or a futures code (kind `futures), after it.
expandColumn:{[ref;byDistinct;t;col;kind]
  if[not col in cols t;'"csv: expand needs a loaded column: ",string col];
  if[not(type t col)in 0 11h;'"csv: expand needs a text column: ",string col];
  strs:$[11h=type t col;string t col;t col];
  size:$[kind=`occ;4;2];
  rows:distinctly[byDistinct;$[kind=`occ;decodeOcc each;decodeFuture[ref]each];strs];
  names:expandNames[col;kind];
  new:names!$[count rows;flip rows;size#enlist()];
  cs:cols t;
  pos:1+cs?col;
  (distinct(pos#cs),names,pos _ cs)#flip(flip t),new}

// @kind data
// @fileoverview The extension for the csv module to register: the rule set financial and the expand and refYear options. See Adding a rule set in the reference.
// name is the rule set, phases the rules of the number phase (bond prices) and the text phase (identifiers and option symbols),
// converters the conversion of rule 180, and reads, adds and post the columns that expand decodes, the ones it adds, and the decoding.
extension:([
  name:`financial;
  defaults;
  check;
  phases:`number`text!(financialNumberRules;financialTextRules);
  converters:(enlist 180)!enlist{[opts;x].Q.fu[toBond32 each;x]};
  reads:{[opts]([expand:key opts`expand])};
  adds:{[opts]([expand:raze expandNames'[key opts`expand;value opts`expand]])};
  post:{[opts;t]expandColumn[$[null opts`refYear;"j"$`year$.z.d;opts`refYear];opts`convertDistinct]/[t;key opts`expand;value opts`expand]}])

export:([check;defaults;extension;toBond32;isBond32;isIsin;isCusip;isSedol;isFigi;isLei;areIsin;areCusip;areSedol;areFigi;areLei;areOcc;decodeOcc;decodeFuture])
