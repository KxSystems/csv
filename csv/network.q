// csv.network: Network addresses: IPv6 addresses, which q has no type for, as GUIDs.
// A submodule of kx.csv, so that it can move to a module of its own. Load it with net:use`kx.csv.network.

([headFirst]):use`..util

// @private
// An IPv6 address with an IPv4 address in its last 32 bits, such as ::ffff:192.0.2.128, written with hex groups only: ::ffff:c000:280.
// Any other string is returned as it is. An IPv4 part that isn't four numbers of 0 to 255 leaves a dot in the string, which is not an address.
embedded:{[str:`C]
  if[not("."in str)&":"in str;:str];
  i:last where":"=str;
  parts:"."vs(i+1)_str;
  if[not(4=count parts)&all{(x within 1 3)}count each parts;:str];
  if[not all{all x in .Q.n}each parts;:str];
  nums:"J"$parts;
  if[any 255<nums;:str];
  hex:string"x"$nums;
  ((i+1)#str),(raze hex 0 1),":",raze hex 2 3}

// @private
// The 8 hex groups of an IPv6 address such as 2001:db8::1, each padded to 4 characters, or () when str isn't one.
groups6:{[str:`C]
  str:embedded str;
  if[not(sum[":"=str]within 2 8)&all str in":",.Q.n,"abcdefABCDEF";:()];
  gap:ss[str;"::"];
  if[(1<count gap)|count ss[str;":::"];:()];
  sides:{$[count x;":"vs x;()]}each$[count gap;(gap[0]#str;(2+gap 0)_str);(str;"")];
  groups:raze sides;
  if[not all(count each groups)within 1 4;:()];
  if[$[count gap;7<count groups;8<>count groups];:()];
  -4#'"0000",/:raze(sides 0;(8-count groups)#enlist"0";sides 1)}

// @kind function
// @fileoverview An IPv6 address such as 2001:db8::1 as a GUID, as q has no IPv6 type. The address is 8 groups of 1 to 4 hex digits, or fewer with one ::, and its last 32 bits can be written as an IPv4 address, as ::ffff:192.0.2.128. A zone such as %eth0, a prefix length such as /64 and brackets are not accepted. Null when the string isn't an address.
// @param str {string} The address.
// @return {guid} The 16 bytes of the address.
// @see isIPv6
// @example toGuid6
// net.toGuid6"2001:db8::1"
toGuid6:{[str:`C]
  $[count g:groups6 str;"G"$"-"sv(raze g 0 1;g 2;g 3;g 4;raze g 5 6 7);0Ng]}

// @kind function
// @fileoverview Whether all strings are IPv6 addresses.
// @param strings {string[]} The strings to check. The first 11 are checked first.
// @return {boolean} 1b when all of them are addresses.
// @see toGuid6
// @example isIPv6
// net.isIPv6("::1";"fe80::1")
isIPv6:{[strings:` ]headFirst[{all 0<count each groups6 each x};strings]}

export:([toGuid6;isIPv6])
