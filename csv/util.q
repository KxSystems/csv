// csv.util: Helpers that the other parts of the csv module share: filters for typed arguments, checks on a sample of strings, and trimming and converting once per distinct value.
// A submodule of kx.csv, so that it can move to a module of its own. Load it with ut:use`kx.csv.util.
//
// The functions of these submodules check the type of their arguments: a parameter written x:`C is a string, x:`S is a list of symbols,
// and x:` followed by a space is a list of strings, as a list of strings is a general list, whose type char is the null symbol.

// @kind function
// @fileoverview A filter function for typed arguments: x:dict returns x when it is a dictionary, and signals a type error otherwise.
// @param x {any} The argument.
// @return {dict} The argument.
dict:{$[99h=type x;x;'`$"type: dictionary is expected"]}

// @kind function
// @fileoverview A filter function for typed arguments: x:table returns x when it is a table, and signals a type error otherwise.
// @param x {any} The argument.
// @return {table} The argument.
table:{$[98h=type x;x;'`$"type: table is expected"]}

// @kind function
// @fileoverview Runs a check on the first 11 values, and only then on all of them, so that most columns that fail stop early.
// @param check {function} A function of a list that returns a boolean.
// @param strings {list} The values to check, such as the distinct strings of a column.
// @return {boolean} 1b when check holds for all the values, and 0b when it fails on the first 11 or on all of them.
// @example headFirst
// ut.headFirst[{all x like"A*"};("AB";"AC")]
headFirst:{[check;strings]
  $[not check 11 sublist strings;0b;
    11<count strings;check strings;
    1b]}

// @kind function
// @fileoverview Applies a function to a list, once per distinct value when asked, with .Q.fu. Values that may all be different, such as IPv6 addresses, only take this path with the convertDistinct option.
// @param byDistinct {boolean} 1b to apply f once per distinct value.
// @param f {function} A function of a list that returns a list of the same length.
// @param strings {list} The values.
// @return {list} f of the values.
// @see headFirst
// @example distinctly
// ut.distinctly[1b;{2*x};1 1 2]
distinctly:{[byDistinct:`b;f;strings]$[byDistinct;.Q.fu[f;strings];f strings]}

// @kind function
// @fileoverview Trims each string, touching only the strings that start or end with a space.
// @param strings {string[]} The strings to trim.
// @return {string[]} The trimmed strings.
// @example trims
// ut.trims("  a";" b";"c ";"")
trims:{[strings:` ]
  padded:where(0<count each strings)&(" "=first each strings)|" "=last each strings;
  strings[padded]:trim each strings padded;
  strings}

// @kind function
// @fileoverview Trims each symbol. trim of a symbol list would drop the null symbols at its ends instead.
// @param syms {symbol[]} The symbols to trim.
// @return {symbol[]} The trimmed symbols.
// @example trimSyms
// ut.trimSyms`$("  a";"";" b ")
trimSyms:{[syms:`S].Q.fu[{`$trims string x};syms]}

export:([dict;table;headFirst;distinctly;trims;trimSyms])
