// csv: load a CSV file into a table, inferring column types from a sample of rows.
// The type rules are a port of csvutil.q (KX, 2009-2020).

// @kind data
// @fileoverview The default options of read, infer, peek and rejects. An options dictionary passed to them overrides any of these.
// @desc  delimiter {char|string} Field delimiter. "" picks one from the file extension: tab for .tsv, | for .psv, otherwise comma.
// @desc  header {boolean} The first line holds the column names. Without one the columns are named col1..colN.
// @desc  rules {symbol[]} Rule sets to add to the basic rules, which always run. `extended also reads dates and times from plain digits such as 20240115. `financial also reads bond prices and instrument identifiers such as ISIN. Both can be combined: `extended`financial.
// @desc  types {dict} Column name to type char, overriding the inferred type. " " skips the column.
// @desc  columns {symbol[]} Load only these columns. Empty loads all.
// @desc  nrows {long} Number of rows to load. Null loads all.
// @desc  skipRows {long} Number of lines to skip at the start of the file, before the header.
// @desc  skipFooter {long} Number of lines to skip at the end of the file.
// @desc  comment {string} Lines that start with this prefix, such as "#", are skipped, wherever they are. "" skips none.
// @desc  sample {long} Number of rows used to infer the types, taken from the start and from evenly spaced places in the file. 0W uses the whole file.
// @desc  frugal {boolean} Narrow integers to int or short and decimals to real when the sampled values fit. Saves memory, but a larger value outside the sample loads as null.
// @desc  symMaxGranularity {long} Text columns load as symbols when under this percentage of the sampled values are distinct.
// @desc  discardEmpty {boolean} Skip empty columns instead of loading them as char.
// @desc  nulls {string[]} Placeholders such as N/A that are ignored when inferring the type, so a numeric column that has them still loads as numbers. Add "NA" for example to extend it.
// @desc  decimal {char} Decimal separator of numbers such as 1.234,56. "," makes "." the thousands separator.
// @desc  dateOrder {symbol} `mdy or `dmy to read dates written with the year last, such as 1/15/2024 or 15.01.2024. Null leaves them to q's date format (\z).
// @desc  merge {dict} New column name to a date and a time column, for example ([ts:`date`time]). The two columns become one timestamp column.
// @desc  convertDistinct {boolean} Convert IPv6 addresses, 12-hour times and the codes that expand splits once per distinct value, with .Q.fu. Faster when values repeat, but it needs more memory when they don't.
// @desc  ragged {symbol} What to do with a line that doesn't have as many fields as the header. `fill loads the missing fields as nulls and drops the extra fields, `skip leaves the line out, and `error signals an error. Only `skip and `error read the file again to find such lines. rejects lists them.
// @desc  strict {boolean} Signal an error when a value doesn't parse as the type of its column, instead of loading it as null. See rejects.
// @desc  glob {boolean} Whether the last part of the file path can be a pattern with the wildcards of like, which matches several files. 0b takes the path as it is.
// @desc  fileColumn {symbol} Name of a symbol column to add, that holds the file each row comes from. Null adds none.
// @desc  trimSpaces {boolean} Strip leading and trailing spaces from text columns, for padded symbols such as "   I".
// @see read
// @example defaults
// .csv.defaults`nrows
// .csv.read[`:data.csv;.csv.defaults,([nrows:10])]
defaults:([
  delimiter:"";          / "" picks by file extension: tab for .tsv, | for .psv, otherwise comma
  header:1b;             / the first line holds the column names
  rules:`$();            / rule sets added to the basic rules: `extended, `financial or both
  types:(`$())!"";       / column!type, overrides the inferred type; " " skips the column
  columns:`$();          / load only these columns (empty: all)
  nrows:0N;              / number of rows to load (null: all)
  skipRows:0;            / lines to skip at the start, before the header
  skipFooter:0;          / lines to skip at the end
  comment:"";            / prefix of lines to skip, such as "#" ("": none)
  batchsize:0N;          / bytes of the file to load at a time, to the next line end (null: all at once)
  postProcess:(::);      / applied to the loaded table, or with batchsize to each batch, whose results are joined; not to an empty table
  sample:5555;           / number of rows used to infer types, from the start and evenly spaced places (0W: all)
  frugal:0b;             / narrow integers to int or short, and decimals to real, when the sampled values fit
  symMaxGranularity:10;  / text columns become symbols when under this % of the sampled values are distinct
  discardEmpty:0b;       / skip empty columns instead of loading them as char
  decimal:".";           / decimal separator; "," reads 1.234,56
  dateOrder:`;           / `mdy or `dmy for dates with the year last; null leaves them to q's \z
  merge:(`$())!();       / new column!(date column; time column), merged into one timestamp column
  nulls:("N/A";"#N/A";"NULL";"null";"NaN";"nan";"None";"-");  / placeholders ignored when inferring the type
  convertDistinct:0b;    / convert IPv6, 12-hour times and expand codes with .Q.fu
  ragged:`fill;          / lines with a number of fields other than the header's: `fill, `skip or `error
  strict:0b;             / signal an error when a value doesn't parse as its column's type
  glob:1b;               / the file name can be a pattern that matches several files
  fileColumn:`;          / name of a symbol column that holds the file of each row (null: none)
  names:`$();            / names for the columns: a list that replaces all of them, or a dictionary of old name to new name
  trimSpaces:0b])        / strip leading and trailing spaces of text columns
  / the extensions add their options when they register: formats from temporal, expand and refYear from financial

// @private
fileHandle:{$[-11h=type x;hsym x;10h=type x;hsym`$x;'"csv: file must be a symbol or a string"]}

// The formats that read recognises and converts are in submodules, so that they can move to modules of their own.
([dict;table;headFirst;distinctly;trims;trimSyms]):use`.util
([toGuid6;isIPv6]):use`.network
([toNumbers;isFormatted]):use`.numeric
([toEpoch;isEpoch;toUtcs;isZoned;toDate;areDates;toTime12;areTimes12;toDateTimes;areDateTimes;toFormat;formatType]):use`.temporal

// @private
// Reject option values that can't work.
check:{[opts:dict]
  if[not(-10h=type opts`decimal)&opts[`decimal]in".,";'"csv: decimal must be . or ,"];
  if[not(-11h=type opts`dateOrder)&opts[`dateOrder]in`$("";"mdy";"dmy");'"csv: dateOrder must be `mdy or `dmy"];
  if[not(type opts`rules)in -11 11h;'"csv: rules must be a symbol or a list of symbols"];
  if[count unknown:((),opts`rules)except`extended,exec distinct name from ruleSets;
    '"csv: unknown rule set(s): ",(", "sv string unknown),". Available: ",", "sv string`extended,exec distinct name from ruleSets];
  {[opts;e]e[`check]opts}[opts]each extensions;
  if[not(-7h=type opts`nrows)&$[null opts`nrows;1b;0<=opts`nrows];'"csv: nrows must be a non-negative long, or null"];
  if[not(-7h=type opts`sample)&$[null opts`sample;0b;0<opts`sample];'"csv: sample must be a positive long, or 0W"];
  if[not $[-7h=type opts`symMaxGranularity;opts[`symMaxGranularity]within 0 100;0b];'"csv: symMaxGranularity must be an integer from 0 to 100"];
  if[not -1h=type opts`header;'"csv: header must be a boolean"];
  if[not -1h=type opts`discardEmpty;'"csv: discardEmpty must be a boolean"];
  if[not -1h=type opts`trimSpaces;'"csv: trimSpaces must be a boolean"];
  if[not(type opts`columns)in -11 11h;'"csv: columns must be a symbol or a list of symbols"];
  types:opts`types;
  if[not $[99h=type types;(11h=abs type key types)&10h=type value types;0b];'"csv: types must be a dictionary of column name to type char"];
  nulls:opts`nulls;
  if[not(10h=type nulls)|(0h=type nulls)&all(type each nulls)in -10 10h;'"csv: nulls must be a string or a list of strings"];
  if[not -1h=type opts`strict;'"csv: strict must be a boolean"];
  if[not{$[-7h=type x;0<=x;0b]}opts`skipRows;'"csv: skipRows must be a non-negative long"];
  if[not{$[-7h=type x;0<=x;0b]}opts`skipFooter;'"csv: skipFooter must be a non-negative long"];
  if[not(type opts`comment)in -10 10h;'"csv: comment must be a string"];
  if[any"\r\n"in opts`comment;'"csv: comment can't hold a line ending"];
  if[not(-11h=type opts`ragged)&opts[`ragged]in`fill`skip`error;'"csv: ragged must be `fill, `skip or `error"];
  if[not{$[-7h=type x;$[null x;1b;0<x];0b]}opts`batchsize;'"csv: batchsize must be a positive long, or null"];
  if[not -1h=type opts`glob;'"csv: glob must be a boolean"];
  if[not -11h=type opts`fileColumn;'"csv: fileColumn must be a symbol"];
  if[not $[(type opts`names)in -11 11h;1b;99h=type opts`names;(11h=abs type key opts`names)&11h=type value opts`names;0b];
    '"csv: names must be a list of symbols or a dictionary of old name to new name"];
  if[not -1h=type opts`frugal;'"csv: frugal must be a boolean"];
  if[not -1h=type opts`convertDistinct;'"csv: convertDistinct must be a boolean"];
  if[not(99h=type opts`merge)&all 2=count each(),value opts`merge;
    '"csv: merge must be a dictionary of new column name to a date and a time column"];
  opts}

// @private
// The nulls option as a list of strings.
nullTokens:{[opts:dict]{(),x}each$[10h=type tokens:opts`nulls;enlist tokens;tokens]}

// @private
// What 0: reads: the bytes from the start option to the end option, or to the end of nrows rows. The whole file when that is all of it.
sourceOf:{[file:`s;opts:dict]
  start:opts`start;
  len:$[null opts`nrows;opts[`end]-start;linesFrom[file;start;opts[`header]+1|opts`nrows;opts`end]];
  $[(start=0)&len=hcount file;file;(file;start;len)]}

// @private
// The rows, from 0, of the lines of the file, from 1 and counting every line, that are rows of the table.
rowOf:{[opts:dict;lines]lines-1+opts[`firstLine]+opts`header}

// @private
// Merge options into the defaults, rejecting unknown keys.
options:{[opts:dict]
  if[count unknown:key[opts]except key defaults;
    '"csv: unknown option(s): ",", "sv string unknown];
  defaults,opts}

// @private
// URLs that were downloaded to temporary files: the file, and the URL it came from.
fetched:(`$())!`$()

// @private
// Whether file is the handle of an http or https URL.
isUrl:{[file:`s]any(string file)like/:(":http://*";":https://*")}

// @private
// The directory for temporary files.
tempDir:{dirs:getenv each`TMPDIR`TEMP`TMP;first(dirs where 0<count each dirs),enlist"/tmp"}

// @private
// The URL that a Location header with target points to from the page at URL base: an absolute URL, one without the scheme, a path on
// the same host, or a path relative to the directory of the page.
locate:{[base:`C;target:`C]
  if[target like"http://*";:`$":",target];
  if[target like"https://*";:`$":",target];
  if[target like"//*";:`$(first[base ss"//"]#base),target];
  host:$[3<=count slashes:base ss"/";(slashes 2)#base;base];
  if[target like"/*";:`$host,target];
  page:$[count marks:where base in"?#";(first marks)#base;base];
  `$$[page~host;host,"/";(1+last where page="/")#page],target}

// @private
// The body of the page at URL file. Follows up to hops redirects, and signals an error for a status other than 200.
// .Q.hg returns the body whatever the status and doesn't follow redirects, so this calls .Q.hmb, which it calls too.
httpGet:{[file:`s;hops:`j]
  response:.Q.hmb[file;`GET;()];
  lines:"\r\n" vs response 0;
  status:"J"$(" " vs first lines)1;
  if[status in 301 302 303 307 308;
    if[hops<=0;'"csv: too many redirects from ",string file];
    headers:lines where(lower lines)like"location:*";
    if[0=count headers;'"csv: redirect without a location from ",string file];
    target:trim 9_first headers;
    :httpGet[locate[string file;target];hops-1]];
  if[status<>200;'"csv: ",string[file]," returned ",first lines];
  response 1}

// @private
// The first bytes of the compressed formats that read can't open, other than gzip.
otherFormats:`bzip2`zstd`xz`zip!(0x425a68;0x28b52ffd;0xfd377a58;0x504b0304)

// @private
// The bytes that the gzip bytes unzip to, with .Q.gz. It returns what it can for a file that ends early, so the size that the file ends with
// must be the size of the result. A file of several gzip members has the size of the last one only, and doesn't pass.
unzip:{[file:`s;bytes:`X]
  if[not .Q.gz[::];'"csv: ",string[file]," is gzip, but zlib isn't loaded in this q process"];
  result:@[.Q.gz;bytes;{[file;error]'"csv: ",string[file]," isn't valid gzip: ",error}[file]];
  if[(count result)<>(256 sv reverse"j"$-4#bytes)mod 4294967296;
    '"csv: ",string[file]," isn't valid gzip: it is cut short, or has several members, which aren't supported"];
  result}

// @private
// The file to read for file: file itself, or a temporary file with the page of a URL, or the unzipped contents of a gzip file.
// Compression is found by the first bytes of the file, not by its name.
fetch:{[file:`s]
  url:isUrl file;
  bytes:$[url;"x"$httpGet[file;5];read1(file;0;4&hcount file)];
  if[count format:where{x~(count x)#y}[;bytes]each value otherFormats;
    '"csv: ",string[file]," is compressed with ",string[(key otherFormats)first format],", which isn't supported. Use gzip"];
  zipped:0x1f8b~2#bytes;
  if[not url|zipped;:file];
  if[not url;bytes:read1 file];
  if[zipped;bytes:unzip[file;bytes]];
  / a random name, so that nobody can guess it and plant a file or a link there first, as q can't create a file exclusively
  tmp:hsym`$tempDir[],"/csv_",(string first -1?0Ng),".tmp";
  if[not()~key tmp;'"csv: temporary file exists: ",string tmp];
  tmp 1:bytes;
  fetched::fetched,(enlist tmp)!enlist file;
  tmp}

// @private
// Delete the temporary files among local.
discard:{[local:`S]
  mine:local where local in key fetched;
  {@[hdel;x;::]}each mine;
  fetched::mine _ fetched}

// @private
// Call fn[files;options] for the arguments of read and its relatives, with the URLs among the files downloaded to temporary
// files that are deleted afterwards.
onFiles:{[params;fn]
  (names;opts):args params;
  / a file that can't be fetched leaves no temporary file of the others behind
  before:key fetched;
  local:@[{fetch each x};names;{[before;error]discard(key fetched)except before;'error}[before]];
  result:.[fn;(local;opts);{[local;error]discard local;'error}[local]];
  discard local;
  result}

// @private
// The files that a file argument names: the file itself when it exists or has no wildcard, and otherwise the files of its
// directory whose names match the last part of the path as like does (* ? [abc]), in order of name.
matchFiles:{[file:`s]
  if[(key file)~file;:enlist file];
  path:1_string file;
  slash:last where"/"=path;
  name:$[null slash;path;(1+slash)_path];
  if[not any name in"*?[";:enlist file];
  dir:$[null slash;".";0=slash;"/";slash#path];
  dirSym:hsym`$dir;
  names:key dirSym;
  names:$[11h=abs type names;(),names;`$()];
  hits:asc names where names like name;
  files:{`$x,$[x~":/";"";"/"],string y}[string dirSym]each hits;
  files:files where{x~key x}each files;
  if[0=count files;'"csv: no file matches ",string file];
  files}

// @private
// Unpack the variadic arguments (file; [delimiter or options]) into (files; options), where files are the files that the
// file argument names.
args:{[params]
  n:count params;
  if[not n in 1 2;'"csv: expected 1 or 2 arguments, but received ",string n];
  file:fileHandle first params;
  opts:$[n=1;defaults;
    99h=type arg:params 1;options arg;
    -10h=type arg;@[defaults;`delimiter;:;arg];
    '"csv: second argument must be a delimiter (char atom) or an options dictionary"];
  / a short or an int is a long
  opts:@[opts;`nrows`skipRows`skipFooter`sample`batchsize`symMaxGranularity;{$[(type x)in -5 -6h;"j"$x;x]}];
  check opts;
  files:$[opts[`glob]&not isUrl file;matchFiles file;enlist file];
  delim:opts`delimiter;
  if[not(-10h=type delim)|""~delim;'"csv: delimiter must be a char atom"];
  if[""~delim;
    ext:lower first files;
    / a name such as data.tsv.gz has the delimiter of data.tsv
    if[ext like"*.gz";ext:`$-3_string ext];
    opts[`delimiter]:$[ext like"*.tsv";"\t";ext like"*.psv";"|";","]];
  opts[`comment]:(),opts`comment;
  (files;opts)}

// @private
// Number of bytes holding n lines of file from byte start, reading no further than byte limit.
// With fewer lines before limit, the whole lines before it, or everything up to the end of the file.
linesFrom:{[file:`s;start:`j;n:`j;limit:`j]
  size:limit-start;
  if[(size<=0)|n<=0;:0];
  pos:0;
  seen:0;
  lastBlock:();
  len:65536;
  / count the newlines a block at a time, doubling the block up to 64 MB, so each byte is read once
  while[pos<size;
    len:len&size-pos;
    b:read1(file;start+pos;len);
    found:sum b=0xa;
    if[n<=seen+found;:1+pos+(where b=0xa)n-seen+1];
    if[found;lastBlock:(pos;len)];
    seen+:found;
    pos+:len;
    len:67108864&2*len];
  if[limit=hcount file;:size];
  / fewer than n lines: the whole lines there are
  $[count lastBlock;1+lastBlock[0]+last where 0xa=read1(file;start+lastBlock 0;lastBlock 1);0]}

// @private
// Number of bytes holding the last n lines of file, or the size of the file if it has fewer.
footBytes:{[file:`s;n:`j]
  size:hcount file;
  if[(n<=0)|size=0;:0];
  len:size&65536;
  / double the length read until it holds more than n newlines or the whole file
  while[(len<size)&n>=sum 0xa=read1(file;size-len;len);len:size&2*len];
  b:read1(file;size-len;len);
  newlines:(size-len)+where b=0xa;
  / the newline that ends the file doesn't start a line
  if[0xa=last b;newlines:-1_newlines];
  $[n<=count newlines;size-1+newlines(count newlines)-n;size]}

// @private
// The part of file that holds the table, as options: start, the byte of the header (or of the first row, without a header)
// after the skipRows lines and the comment lines that follow them; firstLine, the number of lines before it; and end, the
// byte after the last line before the skipFooter lines.
frame:{[file:`s;opts:dict]
  size:hcount file;
  / a UTF-8 byte order mark is not part of the first value
  bom:3*(opts[`skipRows]=0)&0xefbbbf~read1(file;0;3&size);
  start:bom|linesFrom[file;0;opts`skipRows;size];
  firstLine:opts`skipRows;
  prefix:"x"$opts`comment;
  if[count prefix;
    while[(start<size)&prefix~read1(file;start;(count prefix)&size-start);
      start+:linesFrom[file;start;1;size];
      firstLine+:1]];
  `start`end`firstLine!(start;start|size-footBytes[file;opts`skipFooter];firstLine)}

// @private
// The byte where the first line that starts at or after byte pos begins, or limit if there is none before it.
lineStart:{[file:`s;pos:`j;limit:`j]
  if[pos=0;:0];
  len:65536&limit-pos-1;
  while[(len<limit-pos-1)&not 0xa in read1(file;pos-1;len);len:(limit-pos-1)&2*len];
  newline:first where 0xa=read1(file;pos-1;len);
  $[null newline;limit;pos+newline]}

// @private
// Number of places a sample is taken from: the start of the file and evenly spaced places in the rest.
samplePlaces:10

// @private
// The byte ranges (start;length) of the sample: the first rows with the header, then whole lines from evenly spaced
// places in the rest of the file, between the start and end options. The nrows option doesn't limit the sample, so the types don't depend on it. A file with a quoted value over several lines is sampled from its start only,
// as a place in the middle of the file could fall inside such a value.
sampleRanges:{[file:`s;opts:dict]
  n:opts`sample;
  header:opts`header;
  start:opts`start;
  end:opts`end;
  if[n>=0W;:enlist(start;end-start)];
  whole:linesFrom[file;start;header+n;end];
  per:n div samplePlaces;
  if[(end<=start+whole)|per=0;:enlist(start;whole)];
  headLen:linesFrom[file;start;header+n-per*samplePlaces-1;end];
  text:"c"$read1(file;start;headLen);
  if[any 1=(deltas sums["\""=text]where text="\n")mod 2;:enlist(start;whole)];
  headEnd:start+headLen;
  bounds:headEnd+floor(end-headEnd)*(til samplePlaces)%samplePlaces-1;
  starts:lineStart[file;;end]each -1_bounds;
  lens:linesFrom[file;;per;]'[starts;1_bounds];
  (enlist(start;headLen)),flip(starts;lens)}

// @private
// Split line on delim, ignoring delimiters inside double quotes.
splitLine:{[delim:`c;line:`C]
  unquoted:0=(sums line="\"")mod 2;
  starts:0,1+where unquoted&line=delim;
  -1_'starts cut line,delim}

// @private
// Column names: the cleaned-up header, or col1..colN when the file has no header.
colnames:{[file:`s;opts:dict]
  if[0=hcount file;'"csv: empty file"];
  if[opts[`end]<=opts`start;'"csv: no lines left after skipRows, skipFooter and comment"];
  fields:splitLine[opts`delimiter]first read0(file;opts`start;linesFrom[file;opts`start;1;opts`end]);
  names:$[opts`header;
    `${x where x in .Q.an}each fields;
    `$"col",/:string 1+til count fields];
  named:cols .Q.id flip names!(count names)#();
  $[count opts`names;rename[named;opts`names];named]}

// @private
// The names of the columns of a file, given its cleaned names and the names option: a list that replaces them all, or a
// dictionary of old name to new name for some of them. A name must be one that .Q.id keeps, and all must be different.
rename:{[named;given]
  count1:count named;
  named:$[99h=type given;
    [if[count unknown:key[given]except named;'"csv: names renames column(s) that the file doesn't have: ",", "sv string unknown];
      (value[given],named)(key[given],named)?named];
    [given:(),given;
      if[count[given]<>count1;'"csv: names has ",string[count given]," name(s), but the file has ",string[count1]," column(s)"];
      given]];
  if[(count named)<>count distinct named;'"csv: names has a name twice: ",", "sv string(key g)where 1<count each value g:group named];
  if[count changed:named where not named=cols .Q.id flip named!(count named)#();
    '"csv: names can't be used as column names: ",", "sv string changed];
  named}

// @private
// The number of bytes of a file that scanLines reads at a time.
fieldBlock:67108864

// @private
// Whether the delimiters at positions d, a sorted list, put exactly m in each of the lines that start at starts and end at ends.
// It takes the m delimiters that each line should have in turn, so it needs no search. Lines with another number can fail it.
evenFields:{[d:`J;starts:`J;ends:`J;m:`j]
  lines:count ends;
  $[(count d)<>m*lines;0b;m=0;1b;all((d m*til lines)>=starts)&(d(m*til lines)+m-1)<ends]}

// @private
// Run fn on the lines of file that read loads, from the header on, a block of bytes at a time, and return the results.
// fn[b;starts;ends;line;pos] gets the bytes, where the lines start and end in them, the number of the first line (from 1,
// counting every line of the file) and the position of the block in the file.
scanLines:{[file:`s;opts:dict;fn]
  pos:opts`start;
  end:$[null opts`nrows;opts`end;pos+linesFrom[file;pos;opts[`header]+opts`nrows;opts`end]];
  seen:opts`firstLine;
  out:();
  while[pos<end;
    len:fieldBlock&end-pos;
    b:read1(file;pos;len);
    nl:where b=0xa;
    / a block ends at its last newline, or takes the rest of the file when a line is longer
    if[len<end-pos;
      $[count nl;[len:1+last nl;b:len#b];[len:end-pos;b:read1(file;pos;len);nl:where b=0xa]]];
    if[not 0xa=last b;nl,:count b];
    out,:enlist fn[b;0,-1_1+nl;nl;seen+1;pos];
    seen+:count nl;
    pos+:len];
  out}

// @private
// No lines, as oddLines returns them.
noLines:([]line:`long$();fields:`long$();pos:`long$();len:`long$();comment:`boolean$())

// @private
// The lines after the header that read doesn't load as rows as they are, as a table: line (from 1, counting every line
// of the file), fields, the byte position and length of the line, and comment, 1b for a line that starts with the comment
// option. The other lines don't have as many fields as the header (or as the first line, without a header).
// It counts the delimiters of all the lines of a block of bytes at once. A delimiter inside double quotes doesn't count.
// As for 0:, a newline inside double quotes ends the line.
oddLines:{[file:`s;opts:dict]
  block:{[delim;expected;prefix;b;starts;ends;line;pos]
    d:where b=delim;
    q:where b=0x22;
    / a delimiter is inside quotes when an odd number of quotes comes before it on its line, which only lines with a quote can have
    if[count q;
      withQuote:distinct starts bin q;
      lo:d binr starts withQuote;
      inLine:raze lo+til each(d binr ends withQuote)-lo;
      inQuotes:d inLine;
      lineOf:starts bin inQuotes;
      keep:(count d)#1b;
      keep[inLine where 1=((q binr inQuotes)-q binr starts lineOf)mod 2]:0b;
      d:d where keep];
    isComment:$[count prefix;all(b starts+/:til count prefix)=prefix;(count starts)#0b];
    / most files have no odd line, so look for one only when the delimiters aren't evenly spread
    odd:$[(not any isComment)&evenFields[d;starts;ends;expected-1];`long$();where isComment|expected<>1+(d binr ends)-d binr starts];
    ([]line:line+odd;fields:1+(d binr ends odd)-d binr starts odd;pos:pos+starts odd;len:(ends-starts)odd;comment:isComment odd)
    }["x"$first opts`delimiter;count colnames[file;opts];"x"$opts`comment];
  parts:scanLines[file;opts;block];
  lines:$[count parts;raze parts;noLines];
  select from lines where line>opts[`firstLine]+opts`header}

// @private
// Whether all strings parse as type typ. A null result means a value didn't parse,
// and for numeric and temporal types an infinity means it overflowed.
cancast:{[typ:`c;strings]
  bad:typ$"";
  if[not typ in"BXGCS";bad:(min 0#bad;max 0#bad;bad)];
  headFirst[{[typ;bad;s]not any bad in typ$s}[typ;bad];strings]}

// @private
// Whether all strings parse as minute (U) or second (V) values. Out-of-range values print with *, e.g. "V"$"999999".
nostar:{[typ:`c;strings]
  headFirst[{[typ;s]not"*"in raze string typ$s}[typ];strings]}

// @private
// The columns whose last rule is one of these load as strings, and so do those of the rules of an extension that has a converter for them, and the function converts them to the column type. It takes the options and the strings.
// Dates and bond prices convert once per distinct value (.Q.fu), as they repeat. IPv6 addresses and 12-hour times do so only with the
// convertDistinct option, as they may all be different.
converters:601 460 400 105 106 201 300 402 2!(
  {[opts;x]distinctly[opts`convertDistinct;toGuid6 each;x]};
  {[opts;x]toEpoch x};
  {[opts;x]toUtcs x};
  {[opts;x]"j"$toNumbers[opts`decimal;x]};
  {[opts;x]toNumbers[opts`decimal;x]};
  {[opts;x].Q.fu[toDate[opts`dateOrder]each;x]};
  {[opts;x]distinctly[opts`convertDistinct;toTime12 each;x]};
  {[opts;x]toDateTimes[opts`dateOrder;opts`convertDistinct;x]};
  {[opts;x]x})

// @private
// q reads 0/1, t/f and y/n as booleans but true/false and yes/no as 0b, so the columns of rule 502, and those set
// to boolean by the types option, load as symbols and convert here.
tobool:{[x:`S].Q.fu[{lower[x]in`1`t`y`true`yes};x]}

// @private
// Load the sampled rows of file with every value as a symbol, one row per column: c (name) and vals (values).
// Columns left out by the columns option load as char, and aren't analysed.
sampleColumns:{[file:`s;opts:dict;names:`S]
  only:(),opts`columns;
  fmts:(count names)#"S";
  if[count only;fmts[where not names in only]:"C"];
  ranges:sampleRanges[file;opts];
  src:(file;ranges[0;0];ranges[0;1]);
  delim:opts`delimiter;
  sample:$[opts`header;
    names xcol(fmts;enlist delim)0:src;
    flip names!(fmts;delim)0:src];
  places:rest where 0<(rest:1_ranges)[;1];
  blocks:{[file;fmts;delim;r](fmts;delim)0:(file;r 0;r 1)}[file;fmts;delim]each places;
  / the comment lines are left out of the sample, as read leaves them out
  if[count prefix:"x"$opts`comment;
    notComment:{[file;prefix;r]
      b:read1(file;r 0;r 1);
      nl:where b=0xa;
      if[not 0xa=last b;nl,:count b];
      not all(b(0,-1_1+nl)+/:til count prefix)=prefix}[file;prefix];
    sample:sample where opts[`header]_notComment first ranges;
    blocks:{x@\:where y}'[blocks;notComment each places]];
  vals:value flip sample;
  if[count places;vals:vals,'raze each flip blocks];
  if[opts`trimSpaces;vals:{$[11h=type x;trimSyms x;x]}each vals];
  ([]column:cols sample;vals)}

// The schema table that the rule functions build up has one row per column of the file.
// infer returns it without vals and dvals. qtype is "?" while undecided, "n" while maybe numeric,
// and " " for a skipped column. See the reference for the other columns.
//   vals   sampled values, as symbols
//   dvals  distinct non-empty sampled values, as strings

// @private
// Rules 10-30, and the measures the later rules test.
measure:{[schema:table;only:`S;discardEmpty:`b;nulls]
  rows:count first schema`vals;
  schema:update index:`s#i,qtype:"?",rules:(count schema)#(),uncertain:0b,empty:0b,ipAddress:0b,
    distinctCount:0,granularity:0,maxWidth:0,maxDots:0,fitsJ10:0b,fitsJ12:0b from schema;

  / 10: column not asked for
  if[count only;schema:update qtype:" ",(rules:rules,'10) from schema where not column in only];

  / the placeholders are left out of the values the rules test, unless there is nothing else
  schema:update dvals:{[nulls;x]d:string(distinct x)except`;$[count k:d where not d in nulls;k;d]}[nulls]peach vals from schema where(0=count only)|column in only;
  schema:update distinctCount:count each dvals from schema;
  schema:update granularity:floor 0.5+100*distinctCount%rows,maxWidth:{max count each x}peach dvals from schema where 0<distinctCount;

  / 20: long values load as strings; the GUID rules look for 36 or 38 wide strings
  schema:update qtype:"*",(rules:rules,'20) from schema where maxWidth>30;
  / 30: empty column
  schema:update qtype:"C "[discardEmpty],(rules:rules,'30),empty:1b from schema where qtype="?",maxWidth=0;

  schema:update chars:{asc distinct raze x}peach dvals from schema where qtype="?";
  update maxDots:{max sum each"."=x}peach dvals from schema where qtype="?",{"."in x}each chars}

// @private
// Rule 40 and the rules that read numbers, addresses, GUIDs, and the months, dates and timestamps written with delimiters.
numberRules:{[schema:table;ext:`b;frugal:`b;dec:`c;order:`s]
  fits:cancast;
  ipv6:isIPv6;
  epoch:isEpoch;
  zoned:isZoned;
  formatted:isFormatted;
  dates:areDates;
  hasOrder:order in`mdy`dmy;
  dotIsThousands:dec=",";
  allLike:{[pattern;s]all s like pattern};
  digits:{all x in .Q.n};

  / 40: contains a digit, so maybe numeric
  schema:update qtype:"n",(rules:rules,'40) from schema where qtype="?",{any x in .Q.n}each chars;
  / 600: IPv4 address such as 10.0.0.1, loaded as int
  schema:update qtype:"I",(rules:rules,'600),ipAddress:1b from schema
    where qtype="n",maxWidth within 7 15,maxDots=3,{all x in".",.Q.n}each chars,fits["I"]peach dvals;
  / 107: fraction such as 1 3/4, loaded as 1.75
  schema:update qtype:"F",(rules:rules,'107) from schema
    where qtype="n",maxWidth>2,maxDots<2,{all" /"in x}each chars,fits["F"]peach dvals;
  / 602: GUID
  schema:update qtype:"G",(rules:rules,'602) from schema
    where qtype="*",maxWidth=36,maxDots=0,allLike["????????-????-????-????-????????????"]peach dvals,fits["G"]peach dvals;
  / 462: 15 digits, as timespan; a time would lose the precision
  schema:update qtype:"N",(rules:rules,'462),uncertain:1b from schema
    where ext,qtype="n",maxWidth=15,maxDots=0,digits each chars,fits["N"]peach dvals;
  / 363: 9 digits, as time
  schema:update qtype:"T",(rules:rules,'363),uncertain:1b from schema
    where ext,qtype="n",maxWidth=9,maxDots=0,digits each chars,fits["T"]peach dvals;
  / 603: GUID in braces
  schema:update qtype:"G",(rules:rules,'603) from schema
    where qtype="*",maxWidth=38,maxDots=0,allLike["{????????-????-????-????-????????????}"]peach dvals,fits["G"]peach dvals;

  / 601: IPv6 address such as 2001:db8::1, loaded as GUID (q has no IPv6 type)
  schema:update qtype:"G",(rules:rules,'601),ipAddress:1b from schema
    where qtype in"n*?",maxWidth within 2 39,ipv6 peach dvals;
  / 460: Unix epoch of 10, 13, 16 or 19 digits (seconds to nanoseconds) between 2000 and 2100, as timestamp
  schema:update qtype:"P",(rules:rules,'460),uncertain:1b from schema
    where ext,qtype="n",maxWidth within 10 19,maxDots=0,digits each chars,epoch peach dvals;
  / 400: ISO 8601 timestamp that ends in Z or a UTC offset, loaded as UTC
  schema:update qtype:"P",(rules:rules,'400) from schema
    where qtype in"n*",maxWidth within 17 35,zoned peach dvals;

  / 100, 101, 102: integers as longs; with the frugal option, narrowed to the smallest type that holds the sampled values
  schema:update qtype:"J",(rules:rules,'100) from schema
    where qtype="n",maxDots=0,{all x in"+-",.Q.n}each chars,fits["J"]peach dvals;
  schema:update qtype:"I",(rules:rules,'101),uncertain:1b from schema where frugal,qtype="J",maxWidth<12,fits["I"]peach dvals;
  schema:update qtype:"H",(rules:rules,'102),uncertain:1b from schema where frugal,qtype="I",maxWidth<7,fits["H"]peach dvals;

  / 103, 104: decimals as floats; with the frugal option, real when narrower than 9 characters
  schema:update qtype:"F",(rules:rules,'103) from schema
    where qtype="n",maxDots<2,maxWidth>1,not dotIsThousands&{"."in x}each chars,fits["F"]peach dvals;
  schema:update qtype:"E",(rules:rules,'104),uncertain:1b from schema where frugal,qtype="F",maxWidth<9;

  / 105, 106: thousands separators, currency symbols, percent signs or parentheses: 1,234 or $1,234.50 or (5.5) or 12%
  / with the decimal option ",", the separators swap and a . or , alone is enough: 1.234 or 12,5
  fmtChars:".,$%()-+ ",.Q.n,"€£";
  fmtMarks:"$%()€£",$[dotIsThousands;",.";","];
  schema:update qtype:"J",(rules:rules,'105) from schema
    where qtype="n",{not y in x}[;dec]each chars,{all x in y}[;fmtChars]each chars,{any x in y}[;fmtMarks]each chars,formatted[dec]peach dvals;
  schema:update qtype:"F",(rules:rules,'106) from schema
    where qtype="n",{y in x}[;dec]each chars,{all x in y}[;fmtChars]each chars,{any x in y}[;fmtMarks]each chars,formatted[dec]peach dvals;

  / 200: month such as 2024-01
  schema:update qtype:"M",(rules:rules,'200),uncertain:0b from schema
    where qtype="n",maxDots=0,maxWidth=7,allLike["[12][0-9][0-9][0-9]-[01][0-9]"]peach dvals,fits["M"]peach dvals;
  / 260: month such as 202401
  schema:update qtype:"M",(rules:rules,'260),uncertain:1b from schema
    where ext,qtype in"nJIHEF",maxDots<2,maxWidth within 4 7,fits["M"]peach dvals;
  / 201: date with the year last, in the day and month order of the dateOrder option, such as 1/15/2024 or 15.01.2024
  schema:update qtype:"D",(rules:rules,'201),uncertain:0b from schema
    where hasOrder,qtype="n",maxWidth within 8 10,{all x in"/.-",.Q.n}each chars,dates[order]peach dvals;
  / 261: 6 or 8 digits such as 20240115, as date
  schema:update qtype:"D",(rules:rules,'261),uncertain:1b from schema
    where ext,qtype in"JI",maxWidth in 6 8,fits["D"]peach dvals;
  / 202, 203: date with - or / separators, or with dots
  schema:update qtype:"D",(rules:rules,'202),uncertain:0b from schema
    where qtype="n",maxDots=0,maxWidth within 8 10,fits["D"]peach dvals;
  update qtype:"D",(rules:rules,'203),uncertain:0b from schema
    where qtype="n",maxDots=2,maxWidth within 8 10,fits["D"]peach dvals}

// @private
// The rules that read times, date-times and timespans, and the digit-only guesses of the extended set.
timeRules:{[schema:table;ext:`b;order:`s]
  fits:cancast;
  inRange:nostar;
  times12:areTimes12;
  datetimes:areDateTimes;
  hasOrder:order in`mdy`dmy;
  allLike:{[pattern;s]all s like pattern};

  / 360: 6 digits such as 235959, as second
  schema:update qtype:"V",(rules:rules,'360),uncertain:1b from schema
    where ext,qtype in"JI",maxWidth=6,allLike["[012][0-9][0-5][0-9][0-5][0-9]"]peach dvals,inRange["V"]peach dvals;
  / 361: 4 digits such as 2359, as minute
  schema:update qtype:"U",(rules:rules,'361),uncertain:1b from schema
    where ext,qtype in"JH",maxWidth=4,allLike["[012][0-9][0-5][0-9]"]peach dvals,inRange["U"]peach dvals;
  / 300: 12-hour time such as 9:30:00 AM
  schema:update qtype:"T",(rules:rules,'300),uncertain:0b from schema
    where qtype="n",maxWidth within 6 18,times12 peach dvals;
  / 301: hh:mm
  schema:update qtype:"U",(rules:rules,'301),uncertain:0b from schema
    where qtype="n",maxWidth in 4 5,maxDots=0,allLike["*[0-9]:[0-5][0-9]"]peach dvals,fits["U"]peach dvals;
  / 302, 303: hh:mm:ss, as second when there are no milliseconds
  schema:update qtype:"T",(rules:rules,'302),uncertain:0b from schema
    where qtype="n",maxWidth within 7 12,maxDots<2,allLike["*[0-9]:[0-5][0-9]:[0-5][0-9]*"]peach dvals,fits["T"]peach dvals;
  schema:update qtype:"V",(rules:rules,'303),uncertain:0b from schema
    where qtype="T",maxWidth in 7 8,maxDots=0,fits["V"]peach dvals;
  / 362: decimal such as 093000.123, as time
  schema:update qtype:"T",(rules:rules,'362),uncertain:1b from schema
    where ext,qtype in"EF",maxWidth within 7 10,maxDots=1,
      allLike["*[0-9][0-5][0-9][0-5][0-9].*"]peach dvals,fits["T"]peach dvals;

  / 401: date followed by a time
  schema:update qtype:"P",(rules:rules,'401),uncertain:1b from schema
    where qtype="n",maxWidth within 11 29,maxDots<4,
      allLike["[12][0-9][0-9][0-9][ ./-][01][0-9][ ./-][0-3][0-9]*"]peach dvals,fits["P"]peach dvals;
  / 402: date with the year last, then a time, such as 1/15/2024 9:30:00 AM
  schema:update qtype:"P",(rules:rules,'402),uncertain:0b from schema
    where hasOrder,qtype="n",maxWidth within 12 32,datetimes[order]peach dvals;
  / 403, 461: timespan such as 0D09:30:00, or anything else that parses as one
  schema:update qtype:"N",(rules:rules,'403),uncertain:0b from schema
    where qtype="n",maxWidth within 3 28,maxDots=1,allLike["*[0-9]D[0-9]*"]peach dvals,fits["N"]peach dvals;
  schema:update qtype:"N",(rules:rules,'461),uncertain:1b from schema
    where ext,qtype="n",maxWidth within 3 28,maxDots=1,fits["N"]peach dvals;

  / 50: no numeric or temporal rule matched, so back to undecided
  update qtype:"?",(rules:rules,'50),uncertain:0b from schema where qtype="n"}

// @private
// The rules that read chars, booleans, bytes and dates such as 15jan2024.
textRules:{[schema:table;ext:`b]
  fits:cancast;
  allLike:{[pattern;s]all s like pattern};
  boolChars:{all x in"01tTfFyYnN"};
  trueAndFalse:{$[all x in"01tTfFyYnN";(any"0fFnN"in x)and any"1tTyY"in x;0b]};
  hexPair:{$[all x in .Q.n,"abcdefABCDEF";(any .Q.n in x)and any"abcdefABCDEF"in x;0b]};

  / 500: single character
  schema:update qtype:"C",(rules:rules,'500),uncertain:0b from schema where qtype="?",maxWidth=1;
  / 204: date such as 15jan2024
  schema:update qtype:"D",(rules:rules,'204),uncertain:0b from schema
    where qtype="?",maxDots=0,maxWidth within 5 9,
      allLike["*[0-9][a-sA-S][a-uA-U][b-yB-Y][0-9][0-9]*"]peach dvals,fits["D"]peach dvals;

  / 501: 0/1, t/f or y/n, with both a true and a false value
  schema:update qtype:"B",(rules:rules,'501),uncertain:0b from schema where qtype in"JHC",maxWidth=1,maxDots=0,trueAndFalse each chars;
  / 560: only one of those values, such as a column of 0
  schema:update qtype:"B",(rules:rules,'560),uncertain:1b from schema where ext,qtype in"JHC",maxWidth=1,maxDots=0,boolChars each chars;
  / 502: true/false or yes/no, in any case
  schema:update qtype:"B",(rules:rules,'502),uncertain:0b from schema
    where qtype="?",maxWidth within 2 5,{all lower[x]in("true";"false";"yes";"no")}peach dvals;

  / 503: two hex digits, as byte
  update qtype:"X",(rules:rules,'503),uncertain:0b from schema where qtype="?",maxWidth=2,hexPair each chars}

// @private
// Rules 900-901: the fallback for text that no rule recognised, symbols or strings.
finalRules:{[schema:table;maxGranularity:`j]
  / 900: few enough distinct values for symbols
  schema:update qtype:"S",(rules:rules,'900),uncertain:1b from schema where qtype="?",maxWidth>1,granularity<maxGranularity;
  / 901: anything else, as strings
  update qtype:"*",(rules:rules,'901),uncertain:0b from schema where qtype="?"}

// @private
// What an extension gives when it leaves a key out: no options, no rule set, no conversions and no columns of its own.
// name: the rule set, for the rules option, or null for none; its phases then don't run
// defaults: its options, which join defaults
// check: a function of the options that signals an error for a value of its options that can't work, and returns the options
// phases: a function for each phase it has rules in: `number, `time or `text, of the schema and the options, that returns the schema
// converters: a function for each of its rule numbers whose values 0: can't load, of the options and the strings
// reads and adds: functions of the options that give, by option, the columns of the file that post reads and the columns it adds
// post: a function of the options and the loaded table, that returns the table, as for expand
blank:([name:`;defaults:(`$())!();check:{[opts]opts};phases:()!();converters:(`long$())!();reads:{[opts]()!()};adds:{[opts]()!()};post:{[opts;t]t}])

// @private
// The registered extensions, in order. See Adding a rule set in the reference.
extensions:()

// @private
// The registered rule sets, besides the extended rules that are part of the basic ones: one row per set and phase.
// `number runs after the number rules, `time after the time rules and `text after the text rules, before the fallback to symbols and
// strings. Rows of a phase run in order.
ruleSets:([]name:`symbol$();phase:`symbol$();fn:())

// @private
// Register an extension e, a dictionary with any of the keys of blank: its options join defaults, its rule set the rule sets, and its
// converters the converters.
register:{[e:dict]
  if[count unknown:key[e]except key blank;'"csv: unknown key(s) of an extension: ",", "sv string unknown];
  e:blank,e;
  isFn:{(type x)within 100 112};
  if[not -11h=type e`name;'"csv: the name of an extension must be a symbol"];
  if[not(99h=type e`defaults)&(11h=abs type key e`defaults);'"csv: the defaults of an extension must be a dictionary of option to value"];
  if[not(99h=type e`phases)&all(key e`phases)in`number`time`text;'"csv: the phases of an extension are a dictionary of `number, `time or `text to a function"];
  if[not all isFn each value e`phases;'"csv: the phases of an extension are a dictionary of `number, `time or `text to a function"];
  if[not(99h=type e`converters)&all(key e`converters)within(100;999);'"csv: the converters of an extension are a dictionary of rule number to a function"];
  if[not all isFn each value e`converters;'"csv: the converters of an extension are a dictionary of rule number to a function"];
  if[not all isFn each e`check`reads`adds`post;'"csv: check, reads, adds and post of an extension must be functions"];
  if[(not null e`name)&0=count e`phases;'"csv: the rule set ",string[e`name]," of an extension has no phases"];
  if[(null e`name)&count e`phases;'"csv: the phases of an extension need a name"];
  if[count clash:key[e`defaults]inter key defaults;'"csv: options registered twice: ",", "sv string clash];
  if[count clash:key[e`converters]inter key converters;'"csv: converters registered twice for rule(s): ",", "sv string clash];
  if[not null e`name;
    if[e[`name]in`extended,exec name from ruleSets;'"csv: rule set registered twice: ",string e`name];
    ruleSets::ruleSets,([]name:(count e`phases)#e`name;phase:key e`phases;fn:value e`phases)];
  defaults::defaults,e`defaults;
  converters::converters,e`converters;
  extensions,::enlist e;}

register(use`.temporal)`extension
register(use`.financial)`extension

// @private
// The columns of the file that the extensions read, by option.
extReads:{[opts:dict](,/){[opts;e]e[`reads]opts}[opts]each extensions}

// @private
// The columns that the extensions add, by option.
extAdds:{[opts:dict](,/){[opts;e]e[`adds]opts}[opts]each extensions}

// @private
// Run the functions that the enabled rule sets have for a phase.
plugins:{[schema:table;opts:dict;stage:`s]
  enabled:(),opts`rules;
  fns:exec fn from ruleSets where name in enabled,phase=stage;
  {[opts;schema;fn]fn[schema;opts]}[opts]/[schema;fns]}

// @private
// sampleColumns for several files: the sample rows are taken from up to samplePlaces files, the first, the last and evenly spaced
// ones between, and joined. With a sample of 0W, which is all the rows, every file is sampled.
sampleFiles:{[files:`S;opts:dict;fopts;names:`S]
  total:opts`sample;
  / a finite sample takes no more files than it has rows
  k:$[0W=total;count files;total&samplePlaces&count files];
  pick:$[k=1;enlist 0;floor(count[files]-1)*(til k)%k-1];
  / the files share the rows: the quotient each, and the first of them one more for the remainder, as 2 2 1 for 5 rows in 3 files
  shares:$[0W=total;k#0W;(total div k)+(til k)<total mod k];
  picked:{x,(enlist`sample)!enlist y}'[fopts pick;shares];
  parts:sampleColumns[;;names]'[files pick;picked];
  ([]column:first[parts]`column;vals:{x,'y}/[{x`vals}each parts])}

// @private
// Signal an error for a file that doesn't have the columns of the first one, which are names.
sameColumns:{[files:`S;fopts;names:`S]
  if[count mismatch:where not names~/:colnames'[files;fopts];
    '"csv: ",string[files first mismatch]," doesn't have the columns of ",string first files]}

// @private
// Infer the load type of each column from a sample of rows.
guess:{[files:`S;opts:dict]
  fopts:{[opts;file]opts,frame[file;opts]}[opts]each files;
  names:colnames[first files;first fopts];
  if[opts[`fileColumn]in names;'"csv: fileColumn is the name of a column of the file: ",string opts`fileColumn];
  sameColumns[files;fopts;names];
  only:(),opts`columns;
  types:opts`types;
  if[count unknown:only except names;'"csv: unknown column(s) in columns: ",", "sv string unknown];
  if[count unknown:key[types]except names;'"csv: unknown column(s) in types: ",", "sv string unknown];
  if[count unknown:key[opts`formats]except names;'"csv: unknown column(s) in formats: ",", "sv string unknown];
  if[count both:key[types]inter key opts`formats;'"csv: column(s) in both types and formats: ",", "sv string both];
  reads:extReads opts;
  {[names;opt;cs]if[count unknown:cs except names;'"csv: unknown column(s) in ",string[opt],": ",", "sv string unknown]}[names]'[key reads;value reads];
  if[count unknown:raze[value opts`merge]except names;'"csv: unknown column(s) in merge: ",", "sv string unknown];
  / merge and expand add columns, so they must not replace one of the file, or each other's
  loaded:$[count only;names inter only;names];
  mergeNames:key opts`merge;
  adds:extAdds opts;
  replaced:mergeNames where{[loaded;n;srcs](n in loaded)&not n in srcs}[loaded]'[mergeNames;value opts`merge];
  if[count replaced;'"csv: merge would replace column(s) of the file: ",", "sv string replaced];
  {[loaded;opt;cs]if[count replaced:distinct cs inter loaded;'"csv: ",string[opt]," would replace column(s) of the file: ",", "sv string replaced]}[loaded]'[key adds;value adds];
  added:mergeNames,raze value adds;
  if[(count added)<>count distinct added;'"csv: ",(" and "sv string`merge,key adds)," add the same column twice"];
  ext:`extended in(),opts`rules;

  schema:sampleFiles[files;opts;fopts;names];
  schema:measure[schema;only;opts`discardEmpty;nullTokens opts];
  schema:numberRules[schema;ext;opts`frugal;opts`decimal;opts`dateOrder];
  schema:plugins[schema;opts;`number];
  schema:timeRules[schema;ext;opts`dateOrder];
  schema:plugins[schema;opts;`time];
  schema:textRules[schema;ext];
  schema:plugins[schema;opts;`text];
  schema:finalRules[schema;opts`symMaxGranularity];

  / 1: type set by the types option
  / the columns option decides which columns load, so it is the types option that gives way: a type for a column that columns
  / leaves out is ignored
  outside:$[count only;names except only;`$()];
  schema:update qtype:types column,(rules:rules,'1),uncertain:0b from schema where column in key types,not column in outside;

  / 2: type set by the formats option, which reads the column as strings and converts them
  formats:opts`formats;
  ftypes:formatType each formats;
  schema:update qtype:ftypes column,(rules:rules,'2),uncertain:0b from schema where column in key formats,not column in outside;

  / columns that read converts or post-processes after loading, so that 0: with qtype doesn't load them as read does
  post:(raze value opts`merge),raze value extReads opts;
  viaString:(key converters),502;
  padded:opts`trimSpaces;
  schema:update converted:(not qtype=" ")&(((last each rules)in viaString)|(qtype="B")&not(last each rules)in 501 560)|(padded&qtype in"SC*")|column in post from schema;

  schema:update fitsJ12:1b from schema where qtype in"S*",maxWidth<13,{all x in .Q.nA}each chars;
  schema:update fitsJ10:1b from schema where qtype in"S*",maxWidth<11,{all x in .Q.b6}each chars;
  select column,index,qtype,uncertain,empty,fitsJ10,fitsJ12,ipAddress,converted,maxWidth,maxDots,rules,granularity,distinctCount,chars from schema}

// @private
// Replace the date column and the time column in srcs with one timestamp column called name, at the place of the first.
mergeColumns:{[t;name;srcs]
  srcs:(),srcs;
  cs:cols t;
  if[count missing:srcs except cs;'"csv: merge needs loaded column(s): ",", "sv string missing];
  dt:t srcs 0;
  tm:t srcs 1;
  if[not(14h=type dt)&(type tm)in 16 17 18 19h;'"csv: merge takes a date column and a time column"];
  v:("p"$dt)+"n"$tm;
  v[where null dt]:0Np;
  pos:min cs?srcs;
  t:@[t;name;:;v];
  (distinct((pos#cs)except srcs),name,(pos _ cs)except srcs)#t}

// @private
// Load file with the column types in schema, a table from guess, before merge and the extensions build on the columns.
columnsOf:{[file:`s;opts:dict;schema:table]
  delim:opts`delimiter;
  cs:exec column from schema;
  fmts:exec qtype from schema;
  rule:last each exec rules from schema;
  / rules 501 and 560 hold single characters that 0: reads as booleans
  bools:where(fmts="B")&not rule in 501 560;
  fmts[bools]:"S";
  / columns whose last rule has a converter load as strings and convert
  conv:where(rule in key converters)&not fmts=" ";
  fmts[conv]:"*";
  / chars load as strings when trimming, since the character is after the padding
  chars:$[opts`trimSpaces;where fmts="C";`long$()];
  fmts[chars]:"*";
  nrows:opts`nrows;
  src:sourceOf[file;opts];
  names:exec column from schema where not qtype=" ";
  result:$[opts`header;
    names xcol(fmts;enlist delim)0:src;
    flip names!(fmts;delim)0:src];
  if[opts`trimSpaces;result:@[result;cs where fmts in"S*";{$[11h=type x;trimSyms x;trims x]}]];
  result:@[result;cs chars;{first each x}];
  result:@[result;cs bools;tobool];
  result:{[cs;rule;opts;tbl;r]@[tbl;cs where rule=r;converters[r]opts]}[cs;rule;opts]/[result;(distinct rule conv)except 2];
  / each column that has a format has its own
  result:{[formats;tbl;c]@[tbl;c;toFormat formats c]}[opts`formats]/[result;cs where(rule=2)&not fmts=" "];
  $[null nrows;result;nrows sublist result]}

// @private
// Load file with the column types in schema, a table from guess: the columns, merged, and with the columns that the extensions add.
data:{[file:`s;opts:dict;schema:table]
  result:mergeColumns/[columnsOf[file;opts;schema];key opts`merge;value opts`merge];
  {[opts;t;e]e[`post][opts;t]}[opts]/[result;extensions]}

// @private
// The tokens that q reads as booleans: for the columns that load as text and convert with tobool, and for those that 0: reads as
// single characters, which are the first of them.
boolTokens:(enlist"1";enlist"t";enlist"y";"true";"yes";enlist"0";enlist"f";enlist"n";"false";"no")
boolSingles:enlist each"1ty0fn"

// @private
// The values of file that load as null though they hold text, one row per value: column, row (from 0), line (of the file, from 1), text and qtype.
// Placeholders from the nulls option and empty values are not rejects, but boolean columns have no null: any text that isn't a
// boolean, and empty values and placeholders, load as 0b, so they are rejects. A char column is one character, so a longer value is
// a reject. Symbols and strings can't fail.
valueRejects:{[file:`s;opts:dict;schema:table]
  / merge and expand build on the loaded columns, so check the columns as loaded
  loaded:columnsOf[file;opts;schema];
  cs:exec column from schema;
  fmts:exec qtype from schema;
  rule:last each exec rules from schema;
  conv:rule in key converters;
  checked:where(conv|not fmts in" SC*B")&not fmts=" ";
  / only a column that loaded some nulls can have rejects, so the others are not read again
  checked@:where{[loaded;col]any null loaded col}[loaded]each cs checked;
  / a boolean can't load as null, and with trimSpaces a char keeps the first character of a longer value, so these are checked
  / by their text
  bools:where fmts="B";
  chars:where fmts="C";
  if[0=count checked,chars,bools;:([]column:`$();row:`long$();line:`long$();text:();qtype:"")];
  rawFmts:(count fmts)#" ";
  / 0: names the columns it reads in the order of the file
  both:asc checked,chars,bools;
  rawFmts[both]:"*";
  / chars and booleans are read as symbols, as 0: trims the spaces around them, and there are few distinct values to check
  rawFmts[chars,bools]:"S";
  delim:opts`delimiter;
  src:sourceOf[file;opts];
  raw:$[opts`header;
    cs[both]xcol(rawFmts;enlist delim)0:src;
    flip cs[both]!(rawFmts;delim)0:src];
  tokens:nullTokens opts;
  header:opts[`header]+opts`firstLine;
  one:{[loaded;raw;tokens;header;col;qtype]
    nulls:where null loaded col;
    cells:raw[col]nulls;
    trimmed:trims cells;
    bad:nulls where(0<count each trimmed)&not trimmed in tokens;
    ([]column:(count bad)#col;row:bad;line:bad+1+header;text:raw[col]bad;qtype:(count bad)#qtype)}[loaded;raw;tokens;header];
  / the rows of the symbols in cells, from 0, that bad says are rejects, with their text
  badRows:{[header;col;qtype;cells;bad]
    values:distinct cells;
    rows:where cells in values where bad string values;
    ([]column:(count rows)#col;row:rows;line:rows+1+header;text:string cells rows;qtype:(count rows)#qtype)}[opts[`header]+opts`firstLine];
  / a boolean is one of the tokens that q reads as booleans, or the single characters that 0: reads as booleans
  oneBool:{[badRows;raw;col;single]
    valid:$[single;boolSingles;boolTokens];
    badRows[col;"B";raw col;{[valid;x]not(lower x)in valid}valid]}[badRows;raw];
  / a char is one character
  oneChar:{[badRows;raw;tokens;col]
    badRows[col;"C";raw col;{[tokens;x](1<count each x)&not x in tokens}tokens]}[badRows;raw;tokens];
  raze(oneChar each cs chars),(one'[cs checked;fmts checked]),oneBool'[cs bools;(rule in 501 560)bools]}

// @private
// The text of the line of file at byte pos with len bytes, without its line ending.
lineText:{[file:`s;pos:`j;len:`j]
  text:"c"$read1(file;pos;len);
  $["\r"=last text;-1_text;text]}

// @private
// The values of file that load as null though they hold text, and the lines that have a number of fields other than the header's.
// A line has column null, the row of the line, its text, and qtype " ". The values of comment lines are left out, and those of
// ragged lines with the `skip ragged option.
findRejects:{[file:`s;opts:dict;schema:table]
  values:valueRejects[file;opts;schema];
  odd:oddLines[file;opts];
  mode:opts`ragged;
  / read leaves out the comment lines, and the ragged lines with `skip, so their values aren't rejects
  dropped:rowOf[opts;exec line from odd where comment|mode=`skip];
  values:select from values where not row in dropped;
  bad:select from odd where not comment;
  values,([]column:(count bad)#`;row:rowOf[opts;bad`line];line:bad`line;text:lineText[file]'[bad`pos;bad`len];qtype:(count bad)#" ")}

// @private
// The lines of file from oddLines when the ragged or comment options need them, and none otherwise.
oddFor:{[file:`s;opts:dict]
  $[(`fill=opts`ragged)&0=count opts`comment;noLines;oddLines[file;opts]]}

// @private
// The message of the error for the ragged lines, a table from oddLines.
raggedError:{[fields:`j;ragged:table]
  shown:{string[x`line]," has ",string x`fields}each 5 sublist ragged;
  "csv: ",string[count ragged]," line(s) don't have ",string[fields]," fields: line ",(", line "sv shown),
    $[5<count ragged;", and ",string[count[ragged]-5]," more";""],". Use rejects to list them, or set ragged to `skip."}

// @private
// data, without the comment lines of odd (from oddFor), and with the ragged lines left out, or signalling an error for them,
// as the ragged option says.
loadRows:{[file:`s;opts:dict;schema:table;odd:table]
  result:data[file;opts;schema];
  if[0=count odd;:result];
  mode:opts`ragged;
  if[(mode=`error)&count ragged:select from odd where not comment;'raggedError[count schema;ragged]];
  result(til count result)except rowOf[opts;exec line from odd where comment|mode=`skip]}

// @private
// The table t with a column col that holds file in every row, when col isn't null.
withFile:{[file:`s;col:`s;t:table]$[null col;t;@[t;col;:;(count t)#$[file in key fetched;fetched file;file]]]}

// @private
// The rows of the files as one table: each file loads with the types of schema, and the nrows option counts the rows of all of them.
loadFiles:{[files:`S;opts:dict;schema:table]
  parts:();
  left:opts`nrows;
  i:0;
  while[(i<count files)&(i=0)|not left=0;
    file:files i;
    fopts:opts,frame[file;opts];
    fopts[`nrows]:left;
    odd:oddFor[file;fopts];
    t:loadRows[file;fopts;schema;odd];
    if[opts`strict;strictCheck[file;fopts;schema;rowOf[fopts;exec line from odd where comment|fopts[`ragged]=`skip]]];
    parts,:enlist withFile[file;opts`fileColumn;t];
    if[not null left;left-:count t];
    i+:1];
  raze parts}

// @private
// read in batches over the files, as loadFiles does. Returns the results of the postProcess option joined with raze, or the empty
// table of the first file when there are no rows.
readFiles:{[files:`S;opts:dict;schema:table]
  results:();
  left:opts`nrows;
  i:0;
  while[(i<count files)&(i=0)|not left=0;
    file:files i;
    fopts:opts,frame[file;opts];
    fopts[`nrows]:left;
    (loaded;out;first0):readBatches[file;fopts;schema;oddFor[file;fopts]];
    if[0=i;empty:first0];
    results,:out;
    if[not null left;left-:loaded];
    i+:1];
  $[count results;raze results;empty]}

// @private
// Signal an error when the file has values that don't parse as the type of their column, apart from those in the rows skipped.
strictCheck:{[file:`s;opts:dict;schema:table;skipped:`J]
  if[count bad:select from valueRejects[file;opts;schema] where not row in skipped;
    counts:exec count i by column from bad;
    '"csv: ",string[count bad]," value(s) did not parse as the type of their column: ",(", "sv{string[x]," ",string y}'[key counts;value counts]),". Use rejects to list them."]}

// @private
// The byte after the first line ending at or after byte at, or end when there is none before it.
lineEnd:{[file:`s;at:`j;end:`j]
  while[at<end;
    b:read1(file;at;65536&end-at);
    if[count nl:where b=0xa;:at+1+first nl];
    at+:count b];
  end}

// @private
// The start and end bytes of the batches of file, each of about size bytes and ending at a line end.
batchRanges:{[file:`s;opts:dict;size:`j]
  pos:opts`start;
  end:$[null opts`nrows;opts`end;pos+linesFrom[file;pos;opts[`header]+opts`nrows;opts`end]];
  out:();
  while[pos<end;
    stop:lineEnd[file;pos+size-1;end];
    out,:enlist(pos;stop);
    pos:stop];
  out}

// @private
// read file in batches: each batch of lines loads with the types of schema. Returns the number of rows loaded, the results of the
// postProcess option on the batches, which don't include the batches with no rows left, and the first batch.
readBatches:{[file:`s;opts:dict;schema:table;odd:table]
  fn:opts`postProcess;
  mode:opts`ragged;
  if[(mode=`error)&count ragged:select from odd where not comment;'raggedError[count schema;ragged]];
  dropped:rowOf[opts;exec line from odd where comment|mode=`skip];
  ranges:batchRanges[file;opts;opts`batchsize];
  seen:0;
  loaded:0;
  out:();
  i:0;
  while[i<count ranges;
    / the header is in the first batch only
    bopts:opts,`start`end`nrows`header!(ranges[i;0];ranges[i;1];0N;opts[`header]&i=0);
    batch:data[file;bopts;schema];
    n:count batch;
    local:dropped[where dropped within seen,seen+n-1]-seen;
    if[count local;batch:batch(til n)except local];
    if[opts`strict;strictCheck[file;bopts;schema;local]];
    batch:withFile[file;opts`fileColumn;batch];
    seen+:n;
    if[0=i;first0:batch];
    loaded+:count batch;
    if[count batch;out,:enlist fn batch];
    i+:1];
  (loaded;out;first0)}

// @kind function
// @fileoverview Loads a delimited file into a table, inferring the type of each column from a sample of rows.
// @param params {list} A file, optionally followed by a delimiter or an options dictionary. Passed as arguments: read[file], read[file;delimiter] or read[file;options].
// @desc  file {symbol|string} The file to load, for example `:data.csv.
// @desc  delimiter {char} The field delimiter. The default is picked from the file extension.
// @desc  options {dict} Any keys of defaults. Use the delimiter key to set the delimiter together with other options.
// @return {table} One column per column of the file, or what the postProcess option returns.
// @see infer
// @see defaults
// @example read
// .csv:use`kx.csv
// t:.csv.read `:trades.csv
// t:.csv.read[`:trades.psv;"|"]
// t:.csv.read[`:trades.csv;([nrows:1000;rules:`extended;types:([price:"F"])])]
// .csv.read[`:trades.csv;([batchsize:100000000;postProcess:{select from x where size>10000}])]
read:('[{[params]
  onFiles[params;{[files;opts]
    schema:guess[files;opts];
    $[null opts`batchsize;
      [result:loadFiles[files;opts;schema];
        $[count result;opts[`postProcess]result;result]];
      readFiles[files;opts;schema]]}]};enlist])

// @kind function
// @fileoverview Returns the rows that infer samples, to look around in a file: the first rows and blocks of rows from evenly spaced places in the rest of it. The values are symbols, as they are when the types are inferred.
// @param params {list} The same arguments as read: a file, optionally followed by a delimiter or an options dictionary. The sample, columns, skipRows, skipFooter, comment, trimSpaces and header options set what is sampled.
// @return {table} The sampled rows, in the order of the file, one column per column of the file, or of the columns option.
// @see infer
// @see read
// @example peek
// .csv.peek[`:trades.csv;([sample:100])]
peek:('[{[params]
  onFiles[params;{[files;opts]
    fopts:{[opts;file]opts,frame[file;opts]}[opts]each files;
    names:colnames[first files;first fopts];
    sameColumns[files;fopts;names];
    only:(),opts`columns;
    if[count unknown:only except names;'"csv: unknown column(s) in columns: ",", "sv string unknown];
    schema:sampleFiles[files;opts;fopts;names];
    (names where $[count only;names in only;(count names)#1b])#flip exec column!vals from schema}]};enlist])

// @kind function
// @fileoverview Returns the type read would use for each column, with the evidence the type rules used.
// @param params {list} The same arguments as read: a file, optionally followed by a delimiter or an options dictionary.
// @return {table} One row per column of the file: column, index, qtype, uncertain, empty, fitsJ10, fitsJ12, ipAddress, converted, maxWidth, maxDots, rules, granularity, distinctCount and chars.
// @see read
// @example infer
// ty:exec column!qtype from .csv.infer `:trades.csv
// ty[`price]:"F"
// .csv.read[`:trades.csv;([types:ty])]
infer:('[{[params]
  onFiles[params;{[files;opts]guess[files;opts]}]};enlist])

// @kind function
// @fileoverview Returns the values that read would load as null although they hold text, or as a blank char or 0b for a char or boolean column, so you can find what a sample-based type got wrong, and the lines that have a number of fields other than the header's.
// @param params {list} The same arguments as read: a file, optionally followed by a delimiter or an options dictionary.
// @return {table} One row per value, then one per ragged line: column (null for a line), row (from 0), line (of the file, from 1), text and qtype (" " for a line). Empty values and the placeholders of the nulls option are not rejects.
// @see read
// @example rejects
// .csv.rejects[`:trades.csv;([sample:100])]
rejects:('[{[params]
  onFiles[params;{[files;opts]
    if[1<count files;'"csv: rejects takes one file, but the pattern matches ",string count files];
    file:first files;
    findRejects[file;opts,frame[file;opts];guess[files;opts]]}]};enlist])

export:([read;infer;peek;rejects;defaults])
