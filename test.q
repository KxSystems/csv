t:use`kx.test;

t.feature `read;
t.before[{.csv:: use`kx.csv;basic:: `:test/data/basic.csv}];
t.assertMatch[{exec t from meta .csv.read basic};"jfjsCdtpbbCgcj";([name:"basic rules infer types"])];
t.assertMatch[{exec t from meta .csv.read[basic;([rules:`extended])]};"jfjsCdtpbbCgcd";([name:"extended rules read yyyymmdd as date"])];
t.assertMatch[{.csv.read[basic][`note]0};"hello, world 1";([name:"quoted field keeps its delimiter"])];
t.assertMatch[{3#.csv.read[basic]`active};101b;([name:"true and false words load as booleans"])];
t.assertMatch[{first .csv.read[basic]`ts};2024.01.15D09:30:00.123456789;([name:"ISO 8601 timestamp"])];
t.assertMatch[{count .csv.read[basic;([nrows:5])]};5;([name:"nrows limits the rows"])];
t.assertMatch[{count .csv.read[basic;([nrows:0])]};0;([name:"nrows 0 returns an empty table"])];
t.assertMatch[{count .csv.read[basic;([nrows:1000])]};40;([name:"nrows beyond the end returns all rows"])];
t.assertMatch[{.csv.read`:test/data/ipv6.csv};([]ip:"G"$("20010db8-0000-0000-0000-000000000001";"00000000-0000-0000-0000-000000000001";"fe800000-0000-0000-0000-000000010002"));([name:"IPv6 addresses load as GUID"])];
t.assertMatch[{exec ipAddress from .csv.infer`:test/data/ipv6.csv};enlist 1b;([name:"IPv6 sets ipAddress"])];
t.assertMatch[{.csv.read[basic]~.csv.read[string basic]};1b;([name:"file as a string"])];
t.assertMatch[{.csv.read[`:test/data/data.tsv;"\t"]~.csv.read`:test/data/data.tsv};1b;([name:"tsv extension picks a tab delimiter"])];
t.assertMatch[{(delete note from .csv.read`:test/data/data.tsv)~delete note from .csv.read basic};1b;([name:"tsv loads like csv"])];
t.assertMatch[{.csv.read[`:test/data/quoted.csv]};([]ab:1 2;cd:"xy");([name:"quoted header with a delimiter"])];
t.assertMatch[{.csv.read[`:test/data/crlf.csv]};([]a:1 2 3;b:"xyz");([name:"CRLF line endings"])];
t.assertMatch[{cols .csv.read[`:test/data/noheader.csv;([header:0b])]};`$"col",/:string 1+til 14;([name:"no header names columns col1..colN"])];
t.assertMatch[{count .csv.read[`:test/data/noheader.csv;([header:0b])]};40;([name:"no header keeps the first row"])];
t.assertMatch[{.csv.read[`:test/data/noheader.csv;([header:0b;nrows:2;columns:`col1`col4])]};([]col1:1 2;col4:`AAPL`MSFT);([name:"no header with nrows and columns"])];
t.assertMatch[{cols .csv.read[basic;([columns:`sym`id])]};`id`sym;([name:"columns keeps file order"])];
t.assertMatch[{exec t from meta .csv.read[basic;([delimiter:",";columns:`id`ymd;types:([id:"J";ymd:"D"])])]};"jd";([name:"types override inference"])];
t.assertMatch[{cols .csv.read[basic;([types:([sym:" ";empty:" "])])]};`id`price`qty`name`date`time`ts`flag`active`note`uid`ymd;([name:"type space skips a column"])];
t.assertMatch[{cols .csv.read[basic;([discardEmpty:1b])]};`id`price`qty`sym`name`date`time`ts`flag`active`note`uid`ymd;([name:"discardEmpty skips empty columns"])];
t.assertMatch[{meta[.csv.read[basic;([symMaxGranularity:0])]][`sym;`t]};"C";([name:"symMaxGranularity 0 keeps text as strings"])];
t.assertError[{.csv.read[basic;([bad:1])]};"csv: unknown option(s): bad";([name:"unknown option"])];
t.assertError[{.csv.read[basic;([columns:`nope])]};"csv: unknown column(s) in columns: nope";([name:"unknown column"])];
t.assertError[{.csv.read[basic;1]};"csv: second argument must be a delimiter (char atom) or an options dictionary";([name:"bad second argument"])];
t.assertError[{.csv.read[basic;([delimiter:"ab"])]};"csv: delimiter must be a char atom";([name:"bad delimiter option"])];
t.assertError[{.csv.read[basic;",";()!()]};"csv: expected 1 or 2 arguments, but received 3";([name:"too many arguments"])];
t.assertError[{.csv.read[basic;([sample:5.5])]};"csv: sample must be a positive long, or 0W";([name:"option of the wrong type"])];
t.assertMatch[{.csv.read[`:test/data/crlf.csv;([delimiter:"|"])]~.csv.read[`:test/data/crlf.csv;"|"]};1b;([name:"delimiter option matches delimiter argument"])];

t.feature `infer;
t.before[{.csv:: use`kx.csv;basic:: `:test/data/basic.csv}];
t.assertMatch[{cols .csv.infer basic};`column`index`qtype`uncertain`empty`fitsJ10`fitsJ12`ipAddress`converted`maxWidth`maxDots`rules`granularity`distinctCount`chars;([name:"infer columns"])];
t.assertMatch[{exec qtype from .csv.infer basic};"JFJS*DTPBB*GCJ";([name:"infer types"])];
t.assertMatch[{exec qtype from .csv.infer[basic;([sample:3])]};"JFJ**DTPBB*GCJ";([name:"too small a sample cannot tell symbols from strings"])];
t.assertMatch[{exec qtype from .csv.infer[basic;([columns:`id`sym])]};"J  S          ";([name:"infer only some columns"])];
t.assertMatch[{exec qtype from .csv.infer[basic;([frugal:1b])]};"HEHS*DTPBB*GCI";([name:"frugal narrows to short, int and real"])];
t.assertMatch[{exec uncertain from .csv.infer[basic;([frugal:1b])]where column in`id`price};11b;([name:"a narrowed type is uncertain"])];
t.assertError[{.csv.infer[basic;([frugal:1])]};"csv: frugal must be a boolean";([name:"bad frugal"])];
t.assertMatch[{exec qtype from .csv.infer`:test/data/spread.csv};"SJ";([name:"the sample is spread over the file, so later values count"])];
t.assertMatch[{exec qtype from .csv.infer[`:test/data/spread.csv;([frugal:1b])]};"SI";([name:"frugal sees the larger values further down"])];
t.assertMatch[{exec qtype from .csv.infer[`:test/data/spread.csv;([nrows:10])]};"SJ";([name:"nrows doesn't change the types"])];
t.assertMatch[{.csv.read[`:test/data/spread.csv;([frugal:1b])][`n]7999};41999i;([name:"a value from the end of the file loads"])];

t.feature `taq;
t.before[{nonnull:: {"j"$$[0h=type x;sum 0<count each x;sum not null x]};.csv:: use`kx.csv;
  master:: `:test/data/EQY_US_ALL_REF_MASTER_20260401.psv;
  trade:: `:test/data/EQY_US_ALL_TRADE_20260401.psv;
  quote:: `:test/data/EQY_US_ALL_BBO_20260401.psv}];
t.assertMatch[{count .csv.read master};8;([name:"master rows"])];
t.assertMatch[{exec qtype from .csv.infer master};"***C*CBCCJJCFC*JJCJJJBJJJJBBBJJJJBCJJJBJ";([name:"master basic types"])];
t.assertMatch[{exec qtype from .csv.infer[master;([rules:`financial])]};"**SC*CBCCJJCFC*JJCJJJBJJJJBBBJJJJBCJJJBJ";([name:"master financial rules read CUSIP as symbol"])];
t.assertMatch[{.csv.read[master][`Security_Description]0};"AA Mission Acquisition Corp. II";([name:"master text with spaces"])];
t.assertMatch[{(exec c!t from meta .csv.read master)`Unit_Of_Trade`Test_Symbol_Flag};"jb";([name:"single-valued 0/1 stays numeric, Y/N is boolean"])];
t.assertMatch[{.csv.read[master;([rules:`extended])][`Effective_Date]0};2025.10.29;([name:"extended rules read yyyymmdd as date"])];
t.assertMatch[{count .csv.read trade};33;([name:"trade rows"])];
t.assertMatch[{exec qtype from .csv.infer trade};"JC**FFCJJJCCJJB";([name:"trade basic types"])];
t.assertMatch[{exec qtype from .csv.infer[trade;([rules:`extended])]};"NC**FFBJJJCCNNB";([name:"trade extended types"])];
t.assertMatch[{.csv.read[trade;([rules:`extended])][`Time]0};0D15:58:58.872847712;([name:"extended rules read HHMMSSnnnnnnnnn as timespan"])];
t.assertMatch[{.csv.read[trade][`SaleCondition]0};"   I";([name:"leading spaces are kept"])];
t.assertMatch[{cols .csv.read trade};`Time`Exchange`Symbol`SaleCondition`TradeVolume`TradePrice`TradeStopStockIndicator`TradeCorrectionIndicator`SequenceNumber`TradeId`SourceofTrade`TradeReportingFacility`ParticipantTimestamp`TradeReportingFacilityTRFTimestamp`TradeThroughExemptIndicator;([name:"header names with spaces"])];
t.assertMatch[{count .csv.read quote};2844;([name:"quote rows"])];
t.assertMatch[{exec qtype from .csv.infer quote};"JCSFJFJCJCCCCCCJCCCJCCC";([name:"quote basic types"])];
t.assertMatch[{asc distinct .csv.read[quote]`Symbol};`s#`$("YCY";"YHNA U";"ZEOW W";"ZEXIT";"ZIEXT";"ZKPU";"ZOOZ W";"ZXIET");([name:"quote symbols"])];
t.assertMatch[{r:.csv.read quote;(cols r)where 0=nonnull each value flip r};`FINRA_BBO_Indicator`FINRA_ADF_MPID_Indicator`Quote_Cancel_Correction`Retail_Interest_Indicator`LULD_BBO_Indicator`FINRA_ADF_Timestamp`FINRA_ADF_Market_Participant_Quote_Indicator`Security_Status_Indicator;([name:"quote empty columns"])];
t.assertMatch[{count .csv.read[quote;([nrows:100])]};100;([name:"quote nrows"])];

/ NYSE TAQ benchmark results from github.com/KxSystems/NYSETAQBenchmarks results/inmemory/large/20260903_1904
t.feature `results;
t.before[{nonnull:: {"j"$$[0h=type x;sum 0<count each x;sum not null x]};.csv:: use`kx.csv;results:: `:test/data/results.psv}];
t.assertMatch[{count .csv.read results};1584;([name:"results rows"])];
t.assertMatch[{exec qtype from .csv.infer results};"SSSJSSCSJ*SJJJJJJJJ";([name:"results basic types, repeated 19-char solution is a symbol"])];
t.assertMatch[{max count each .csv.read[results]`query};842;([name:"long text field"])];
t.assertMatch[{"select sym, time, price, size, stop, cond, ex from trade where source = \"N\"" in .csv.read[results]`query};1b;([name:"double quotes inside a field"])];
t.assertMatch[{r:.csv.read[results]`run2ioKB;(.Q.ty r;nonnull r;"j"$sum null r)};("j";1452;132);([name:"column of 0 and empty keeps its nulls"])];
t.assertMatch[{r:.csv.read[results]`format;(nonnull r;"j"$sum null r)};0 1584;([name:"empty column"])];
t.assertMatch[{count distinct .csv.read[results]`status};2;([name:"distinct status values"])];

t.feature `formats;
t.before[{.csv:: use`kx.csv;formats:: `:test/data/formats.csv;ext:: ([rules:`extended]);fin:: ([rules:`financial])}];
t.assertMatch[{exec qtype from .csv.infer formats};"PJJJJFFFJM****";([name:"formats basic types"])];
t.assertMatch[{exec qtype from .csv.infer[formats;ext]};"PPPPPFFFJM****";([name:"formats extended types"])];
t.assertMatch[{exec qtype from .csv.infer[formats;fin]};"PJJJJFFFJMFSSS";([name:"formats financial types"])];
t.assertMatch[{.csv.infer[formats;([rules:`extended`financial])]~.csv.infer[formats;([rules:`financial`extended])]};1b;([name:"rule sets in any order"])];
t.assertMatch[{.csv.read[formats]`iso};2024.01.15D09:30:00.123000000 2024.01.15D04:00:00 2024.01.15D14:30:00;([name:"ISO timestamps with Z and offsets load as UTC"])];
t.assertMatch[{.csv.read[formats;ext]`epochs};2024.01.15D09:30:00 2024.01.15D09:30:01 2024.01.15D09:30:02;([name:"epoch seconds"])];
t.assertMatch[{.csv.read[formats;ext]`epochms};2024.01.15D09:30:00.123 2024.01.15D09:30:00.124 2024.01.15D09:30:00.125;([name:"epoch milliseconds"])];
t.assertMatch[{.csv.read[formats;ext]`epochus};2024.01.15D09:30:00.123456000 2024.01.15D09:30:00.123457000 2024.01.15D09:30:00.123458000;([name:"epoch microseconds"])];
t.assertMatch[{.csv.read[formats;ext]`epochns};2024.01.15D09:30:00.123456789 2024.01.15D09:30:00.123456790 2024.01.15D09:30:00.123456791;([name:"epoch nanoseconds"])];
t.assertMatch[{exec qtype from .csv.infer[formats]where column=`epochms};enlist"J";([name:"epoch is a long under the basic rules"])];
t.assertMatch[{.csv.read[formats]`amount`percent`accounting`qty};(1234.5 99 5.25;1.25 2 3.5;-1234.5 -5 7;1234567 12 1000);([name:"thousands separators, currency, percent and accounting negatives"])];
t.assertMatch[{.csv.read[formats]`month};2024.01 2024.02 2024.03m;([name:"yyyy-mm month"])];
t.assertMatch[{.csv.read[formats;fin]`bond};99.5 99.515625 100.5078125;([name:"bond price in 32nds"])];
t.assertMatch[{.csv.read[formats;fin]`isin`cusip`occ};(`US0378331005`US5949181045`US0231351067;`037833100`88160R101`02079K107;`$("AAPL  240119C00150000";"MSFT  240119P00300500";"SPY   240621C00500000"));([name:"ISIN, CUSIP and OCC symbols load as symbols with the financial rules"])];
t.assertMatch[{exec qtype from .csv.infer[`:test/data/nulls.csv]};"JCB";([name:"null placeholders don't stop a numeric column"])];
t.assertMatch[{.csv.read[`:test/data/nulls.csv]`qty};5 0N 0N 7 0N;([name:"null placeholders load as null"])];
t.assertMatch[{exec qtype from .csv.infer[`:test/data/nulls.csv;([nulls:()])]};"*CB";([name:"nulls option can be emptied"])];
t.assertMatch[{.csv.read[`:test/data/padded.csv;([trimSpaces:1b])]`sym};(enlist"I";"ZOOZ W";enlist"I";"ZOOZ W";enlist"I");([name:"trimSpaces strips padded text"])];
t.assertMatch[{.csv.read[`:test/data/padded.csv]`sym};("   I";"ZOOZ W";"   I";"ZOOZ W";"   I");([name:"text keeps its padding by default"])];
t.assertMatch[{.csv.read[`:test/data/padempty.csv;([trimSpaces:1b;types:([sym:"S"])])]`sym};``A`B`A`;([name:"trimSpaces keeps the empty symbols at the ends of a column"])];

t.feature `options;
t.before[{.csv:: use`kx.csv}];
t.assertError[{.csv.read[`:test/data/mergeclash.csv;([merge:(enlist`ts)!enlist`date`time])]};"csv: merge would replace column(s) of the file: ts";([name:"merge doesn't replace a column of the file"])];
t.assertError[{.csv.read[`:test/data/mergeexpand.csv;([merge:(enlist`optRoot)!enlist`date`time;expand:(enlist`opt)!enlist`occ])]};"csv: merge and expand add the same column twice";([name:"merge and expand don't add the same column"])];
t.assertMatch[{cols .csv.read[`:test/data/twocols.csv;([header:0b;names:`x`y])]};`x`y;([name:"names a file without a header"])];
t.assertMatch[{.csv.read[`:test/data/twocols.csv;([header:0b;names:`x`y])]`x};1 3;([name:"the first line is data without a header"])];
t.assertMatch[{.csv.read[`:test/data/bomheader.csv;([names:`k`v])]};([]k:1 2;v:"ab");([name:"names replace the names of the header, which is not a row"])];
t.assertMatch[{cols .csv.read[`:test/data/basic.csv;([names:(`id`price`sym!`ident`px`symbol)])]};`ident`px`qty`symbol`name`date`time`ts`flag`active`note`uid`empty`ymd;([name:"a dictionary renames some of the columns"])];
t.assertMatch[{(cols .csv.read[`:test/data/basic.csv;([names:([id:`ident;price:`px])])])~cols .csv.read[`:test/data/basic.csv;([names:`id`price!`ident`px])]};1b;([name:"a dictionary literal gives the same names"])];
t.assertMatch[{cols .csv.read[`:test/data/twocols.csv;([header:0b;names:(enlist`col2)!enlist`b])]};`col1`b;([name:"a dictionary renames the colN names without a header"])];
t.assertMatch[{exec column from .csv.infer[`:test/data/basic.csv;([names:(enlist`id)!enlist`ident])]where column in`ident`price};`ident`price;([name:"infer has the new names"])];
t.assertMatch[{cols .csv.peek[`:test/data/basic.csv;([sample:3;names:(enlist`id)!enlist`ident;columns:`ident`price])]};`ident`price;([name:"peek has the new names"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([names:(enlist`id)!enlist`ident;types:(enlist`ident)!enlist"H";columns:`ident`price;nrows:2])]`ident};1 2h;([name:"types and columns use the new names"])];
t.assertMatch[{cols .csv.read[`:test/data/mergeclash.csv;([names:(enlist`ts)!enlist`other;merge:(enlist`ts)!enlist`date`time])]};`ts`other`px;([name:"merge can use the old name of a renamed column"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([names:(enlist`id)!enlist`ident;batchsize:100])]~.csv.read[`:test/data/basic.csv;([names:(enlist`id)!enlist`ident])]};1b;([name:"names in batches"])];
t.assertMatch[{cols .csv.read["test/data/glob/day*.csv";([comment:"#";names:`a1`b1`c1])]};`a1`b1`c1;([name:"names for the files of a pattern"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([names:`a`b])]};"csv: names has 2 name(s), but the file has 14 column(s)";([name:"a list needs a name for each column"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([names:(enlist`nope)!enlist`x])]};"csv: names renames column(s) that the file doesn't have: nope";([name:"a dictionary renames columns of the file"])];
t.assertError[{.csv.read[`:test/data/twocols.csv;([header:0b;names:`x`x])]};"csv: names has a name twice: x";([name:"names are different"])];
t.assertError[{.csv.read[`:test/data/twocols.csv;([names:(`col1`col2)!`z`z;header:0b])]};"csv: names has a name twice: z";([name:"a dictionary can't give two columns one name"])];
t.assertError[{.csv.read[`:test/data/twocols.csv;([header:0b;names:`x`type])]};"csv: names can't be used as column names: type";([name:"a q keyword is not a name"])];
t.assertError[{.csv.read[`:test/data/twocols.csv;([header:0b;names:`x`i])]};"csv: names can't be used as column names: i";([name:"i is not a name"])];
t.assertError[{.csv.read[`:test/data/twocols.csv;([header:0b;names:(`x;`$"a b")])]};"csv: names can't be used as column names: a b";([name:"a name with a space is not a name"])];
t.assertError[{.csv.read[`:test/data/twocols.csv;([header:0b;names:(`x;`)])]};"csv: names can't be used as column names: ";([name:"an empty name is not a name"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([names:5])]};"csv: names must be a list of symbols or a dictionary of old name to new name";([name:"names are symbols"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([names:(enlist`id)!enlist"x"])]};"csv: names must be a list of symbols or a dictionary of old name to new name";([name:"the new names are symbols"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([names:(enlist`id)!enlist`price])]};"csv: names has a name twice: price";([name:"a rename can't take the name of another column"])];
t.assertMatch[{cols .csv.read`:test/data/names.csv};`x`x1`x11`X`a`a_`a1`ab`ab1`type1`nave;([name:"column names: cleaned, prefixed, made different, keyword suffix, non-ASCII dropped"])];
t.assertMatch[{cols .csv.read[`:test/data/names.csv;([header:0b])]};`$"col",/:string 1+til 11;([name:"column names without a header"])];
t.assertMatch[{exec column from .csv.infer`:test/data/names.csv};`x`x1`x11`X`a`a_`a1`ab`ab1`type1`nave;([name:"infer has the cleaned names"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([nrows:5i])]~.csv.read[`:test/data/basic.csv;([nrows:5])]};1b;([name:"an int or a short is a long: nrows"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([sample:100h])]~.csv.read[`:test/data/basic.csv;([sample:100])]};1b;([name:"an int or a short is a long: sample"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([nrows:-1])]};"csv: nrows must be a non-negative long, or null";([name:"nrows is not negative"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([nrows:2.5])]};"csv: nrows must be a non-negative long, or null";([name:"nrows is a long"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([sample:0])]};"csv: sample must be a positive long, or 0W";([name:"sample is positive"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([sample:0N])]};"csv: sample must be a positive long, or 0W";([name:"sample is not null"])];
t.assertMatch[{count .csv.read[`:test/data/basic.csv;([sample:0W])]};40;([name:"sample 0W is every row"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([symMaxGranularity:101])]};"csv: symMaxGranularity must be an integer from 0 to 100";([name:"symMaxGranularity over 100"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([symMaxGranularity:-1])]};"csv: symMaxGranularity must be an integer from 0 to 100";([name:"symMaxGranularity under 0"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([symMaxGranularity:`a])]};"csv: symMaxGranularity must be an integer from 0 to 100";([name:"symMaxGranularity is an integer"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([symMaxGranularity:12.5])]};"csv: symMaxGranularity must be an integer from 0 to 100";([name:"symMaxGranularity is not a float"])];
t.assertMatch[{count .csv.read[`:test/data/basic.csv;([symMaxGranularity:12i])]};40;([name:"symMaxGranularity can be an int"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([header:1])]};"csv: header must be a boolean";([name:"header is a boolean"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([discardEmpty:`yes])]};"csv: discardEmpty must be a boolean";([name:"discardEmpty is a boolean"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([trimSpaces:"y"])]};"csv: trimSpaces must be a boolean";([name:"trimSpaces is a boolean"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([columns:"id"])]};"csv: columns must be a symbol or a list of symbols";([name:"columns are symbols"])];
t.assertMatch[{cols .csv.read[`:test/data/basic.csv;([columns:`id])]};enlist`id;([name:"columns can be one symbol"])];
t.assertError[{.csv.read[`:test/data/basic.csv;(enlist`types)!enlist`id`price]};"csv: types must be a dictionary of column name to type char";([name:"types is a dictionary"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([types:(enlist`id)!enlist 5])]};"csv: types must be a dictionary of column name to type char";([name:"the types are chars"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([nulls:5])]};"csv: nulls must be a string or a list of strings";([name:"nulls are strings"])];
t.assertMatch[{.csv.read[`:test/data/nulls.csv;([nulls:"N/A"])]~.csv.read[`:test/data/nulls.csv;([nulls:enlist"N/A"])]};1b;([name:"nulls can be one string"])];
t.assertMatch[{count .csv.read[`:test/data/basic.csv;([nulls:()])]};40;([name:"nulls can be empty"])];
t.assertMatch[{.csv.read[`:test/data/bomnoheader.csv;([header:0b])]};([]col1:1 3;col2:2 4);([name:"a byte order mark is not part of the first value"])];
t.assertMatch[{.csv.read[`:test/data/bomheader.csv]};([]id:1 2;name:"ab");([name:"a byte order mark is not part of the first name"])];
t.assertMatch[{.csv.read[`:test/data/bomnoheader.csv;([header:0b;skipRows:0])]`col1};1 3;([name:"a byte order mark with skipRows 0"])];
t.assertMatch[{.csv.read[`:test/data/mergeclash.csv;([columns:`date`time`px;merge:(enlist`ts)!enlist`date`time])]`ts};2024.01.15D09:30:00.123000000 2024.01.15D09:31:00.000000000;([name:"merge can use the name of a column that columns leaves out"])];
t.assertMatch[{cols .csv.read[`:test/data/mergeclash.csv;([merge:(enlist`date)!enlist`date`time])]};`date`ts`px;([name:"merge can use the name of one of its own columns"])];
t.assertError[{.csv.read[`:test/data/expandclash.csv;([expand:(enlist`opt)!enlist`occ])]};"csv: expand would replace column(s) of the file: optRoot";([name:"expand doesn't replace a column of the file"])];
t.assertMatch[{cols .csv.read[`:test/data/expandclash.csv;([columns:`opt`px;expand:(enlist`opt)!enlist`occ])]};`opt`optRoot`optExpiry`optPutCall`optStrike`px;([name:"expand can use the name of a column that columns leaves out"])];
t.assertMatch[{cols .csv.read[`:test/data/basic.csv;([columns:enlist`id;types:(enlist`sym)!enlist"S"])]};enlist`id;([name:"columns decides: types for a column it leaves out doesn't load it"])];
t.assertMatch[{exec column from .csv.infer[`:test/data/basic.csv;([columns:enlist`id;types:(enlist`sym)!enlist"S"])]where not qtype=" "};enlist`id;([name:"columns decides: infer skips a column that types names"])];
t.assertMatch[{cols .csv.read[`:test/data/basic.csv;([columns:enlist`id;formats:(enlist`date)!enlist"%Y-%m-%d"])]};enlist`id;([name:"columns decides: formats for a column it leaves out doesn't load it"])];
t.assertMatch[{type .csv.read[`:test/data/basic.csv;([columns:`id`sym;types:(enlist`sym)!enlist"*"])]`sym};0h;([name:"types applies to a column that columns keeps"])];
t.assertMatch[{cols .csv.read[`:test/data/basic.csv;([columns:`id`sym`price;types:(enlist`sym)!enlist" "])]};`id`price;([name:"a type of space skips a column that columns keeps"])];
t.assertMatch[{.csv.read[`:test/data/decimal.csv;([decimal:","])]};([]amount:1234.56 12.5 -3.25 0n;qty:1234 5678 90 0N);([name:"decimal comma reads 1.234,56, and an empty value as null"])];
t.assertMatch[{exec qtype from .csv.infer`:test/data/decimal.csv};"*F";([name:"decimal comma is off by default"])];
t.assertError[{.csv.read[`:test/data/decimal.csv;([decimal:";"])]};"csv: decimal must be . or ,";([name:"bad decimal"])];
t.assertMatch[{.csv.read[`:test/data/dates.csv;([dateOrder:`mdy])]`when};2024.01.15 2024.01.02 2024.12.31;([name:"dateOrder mdy"])];
t.assertMatch[{.csv.read[`:test/data/dmy.csv;([dateOrder:`dmy])]`when};2024.01.15 2024.01.02 2024.12.31;([name:"dateOrder dmy with / and . separators"])];
t.assertMatch[{.csv.read[`:test/data/dates.csv;([dateOrder:`mdy])]`stamp};2024.01.15D09:30:00 2024.01.15D14:45:30.5 2024.12.31D21:05:00;([name:"date and time with the year last"])];
t.assertMatch[{.csv.read[`:test/data/dates.csv]`clock};09:30:00.000 00:00:00.000 13:15:00.000;([name:"12-hour times"])];
t.assertError[{.csv.read[`:test/data/dates.csv;([dateOrder:`ymd])]};"csv: dateOrder must be `mdy or `dmy";([name:"bad dateOrder"])];
t.assertMatch[{.csv.read[`:test/data/merge.csv;([merge:(enlist`ts)!enlist`date`time])]};([]ts:(2024.01.15D09:30:00.123;2024.01.15D09:31:00;0Np);px:10 11 12);([name:"merge date and time columns"])];
t.assertMatch[{cols .csv.read[`:test/data/merge.csv;([merge:(enlist`date)!enlist`date`time])]};`date`px;([name:"merge into a source column name"])];
t.assertError[{.csv.read[`:test/data/merge.csv;([merge:(enlist`ts)!enlist`date`nope])]};"csv: unknown column(s) in merge: nope";([name:"merge unknown column"])];
t.assertError[{.csv.read[`:test/data/merge.csv;([merge:(enlist`ts)!enlist`px`time])]};"csv: merge takes a date column and a time column";([name:"merge needs a date"])];

t.feature `financial;
t.before[{.csv:: use`kx.csv;ids:: `:test/data/identifiers.csv;fin:: ([rules:`financial])}];
t.assertMatch[{exec qtype from .csv.infer ids};"***";([name:"identifiers are strings without the financial rules"])];
t.assertMatch[{exec qtype from .csv.infer[ids;fin]};"SSS";([name:"SEDOL, FIGI and LEI load as symbols"])];
t.assertMatch[{exec rules from .csv.infer[ids;fin]};(40 50 683;40 50 684;40 50 685);([name:"SEDOL, FIGI and LEI rules"])];
t.assertMatch[{.csv.read[ids;fin]`figi};`BBG000BLNNH6`BBG000B9XRY4`BBG000BPH459;([name:"FIGI values"])];
t.assertMatch[{exec qtype from .csv.infer[`:test/data/expand.csv;fin]};"S*J";([name:"option symbols are symbols"])];
t.assertMatch[{.csv.read[`:test/data/expand.csv;([expand:(enlist`opt)!enlist`occ])]};
  ([]opt:("AAPL  240119C00150000";"MSFT  240119P00300500";"SPY   240621C00500000");optRoot:`AAPL`MSFT`SPY;optExpiry:2024.01.19 2024.01.19 2024.06.21;optPutCall:"CPC";optStrike:150 300.5 500f;fut:("ESZ4";"ESH25";"6EM5");px:10 11 12);([name:"expand option symbols"])];
t.assertMatch[{.csv.read[`:test/data/expand.csv;([expand:(enlist`fut)!enlist`futures;refYear:2024])]`futRoot`futExpiry};(`ES`ES`6E;2024.12 2025.03 2025.06m);([name:"expand futures codes, 1-digit year after refYear"])];
t.assertMatch[{.csv.read[`:test/data/expand.csv;([expand:(enlist`fut)!enlist`futures;refYear:2030])]`futExpiry};2034.12 2025.03 2035.06m;([name:"refYear moves the decade of 1-digit years only"])];
t.assertMatch[{cols .csv.read[`:test/data/expand.csv;([expand:(enlist`fut)!enlist`futures])]};`opt`fut`futRoot`futExpiry`px;([name:"expanded columns follow the source"])];
t.assertError[{.csv.read[`:test/data/expand.csv;([expand:(enlist`nope)!enlist`occ])]};"csv: unknown column(s) in expand: nope";([name:"expand unknown column"])];
t.assertError[{.csv.read[`:test/data/expand.csv;([expand:(enlist`opt)!enlist`bad])]};"csv: expand must be a dictionary of column name to `occ or `futures";([name:"expand unknown kind"])];
t.assertError[{.csv.read[`:test/data/expand.csv;([rules:`basic])]};"csv: unknown rule set(s): basic. Available: extended, financial";([name:"basic is not a rule set"])];

t.feature `rejects;
t.before[{.csv:: use`kx.csv;rej:: `:test/data/rejects.csv;small:: ([sample:3;frugal:1b])}];
t.assertMatch[{.csv.rejects[rej;small]};([]column:`id`price`when;row:4 3 3;line:6 5 5;text:("70000";"abc";"2024-13-45");qtype:"HED");([name:"rejects lists values outside the sample that don't parse"])];
t.assertMatch[{count .csv.rejects rej};0;([name:"no rejects when the sample is the whole file"])];
t.assertMatch[{count .csv.rejects`:test/data/basic.csv};0;([name:"no rejects in a clean file"])];
t.assertMatch[{exec row from .csv.rejects[rej;([types:(enlist`price)!enlist"J"])]};0 1 2 3;([name:"rejects under a types override, nulls placeholders are not rejects"])];
t.assertMatch[{exec row from .csv.rejects[`:test/data/padded.csv;([trimSpaces:1b;types:(enlist`side)!enlist"J"])]};0 1 2 3 4;([name:"rejects with trimSpaces"])];
t.assertError[{.csv.read[rej;small,([strict:1b])]};"csv: 3 value(s) did not parse as the type of their column: id 1, price 1, when 1. Use rejects to list them.";([name:"strict signals an error"])];
t.assertMatch[{.csv.read[rej;small]`id};1 2 3 4 0Nh;([name:"values that don't parse load as null by default"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([strict:1b])]~.csv.read`:test/data/basic.csv};1b;([name:"strict reads a clean file as usual"])];
t.assertMatch[{count .csv.rejects[`:test/data/formats.csv;([rules:`extended`financial;decimal:"."])]};0;([name:"converted columns have no rejects when they parse"])];
t.assertError[{.csv.read[rej;([strict:1])]};"csv: strict must be a boolean";([name:"bad strict"])];
t.assertMatch[{o:([dateOrder:`mdy]);.csv.read[`:test/data/dates.csv;o]~.csv.read[`:test/data/dates.csv;o,([convertDistinct:1b])]};1b;([name:"convertDistinct gives the same 12-hour times and date-times"])];
t.assertMatch[{.csv.read[`:test/data/ipv6.csv]~.csv.read[`:test/data/ipv6.csv;([convertDistinct:1b])]};1b;([name:"convertDistinct gives the same IPv6 addresses"])];
t.assertMatch[{o:([expand:`opt`fut!`occ`futures;refYear:2024]);.csv.read[`:test/data/expand.csv;o]~.csv.read[`:test/data/expand.csv;o,([convertDistinct:1b])]};1b;([name:"convertDistinct gives the same expanded codes"])];
t.assertError[{.csv.read[`:test/data/ipv6.csv;([convertDistinct:1])]};"csv: convertDistinct must be a boolean";([name:"bad convertDistinct"])];

t.feature `chunked;
t.before[{
  .csv:: use`kx.csv;
  trade:: `:test/data/EQY_US_ALL_TRADE_20260401.psv;
  topts:: ([types:([Symbol:"S"])]);
  / the recipe of the reference: types of infer, header dropped from the first chunk
  chunkLoad:: {[f;o]
    i:.csv.infer[f;o];
    if[any i`converted;'"csv: these columns need read"];
    ty::exec qtype from i;
    names::exec column from i where not qtype=" ";
    atStart::1b;
    out::();
    .Q.fsn[{if[atStart;x:1_x;atStart::0b];out,::enlist flip names!(ty;"|")0:x};f;2000];
    raze out}}];
t.assertMatch[{exec column from .csv.infer[`:test/data/basic.csv]where converted};enlist`active;([name:"converted: booleans that 0: can't read"])];
t.assertMatch[{exec column from .csv.infer[`:test/data/formats.csv;([rules:`extended`financial])]where converted};`iso`epochs`epochms`epochus`epochns`amount`percent`accounting`qty`bond;([name:"converted: formats that read converts"])];
t.assertMatch[{exec column from .csv.infer[`:test/data/padded.csv;([trimSpaces:1b])]where converted};`sym`side;([name:"converted: text with trimSpaces"])];
t.assertMatch[{exec column from .csv.infer[`:test/data/merge.csv;([merge:(enlist`ts)!enlist`date`time])]where converted};`date`time;([name:"converted: merged columns"])];
t.assertMatch[{exec column from .csv.infer[`:test/data/expand.csv;([expand:(enlist`opt)!enlist`occ])]where converted};enlist`opt;([name:"converted: expanded columns"])];
t.assertMatch[{exec column from .csv.infer[`:test/data/basic.csv;([types:`id`active!"JS"])]where converted};`symbol$();([name:"converted: types override leaves nothing to convert"])];
t.assertMatch[{exec column from .csv.infer[`:test/data/basic.csv;([columns:`id`active])]where converted};enlist`active;([name:"converted: skipped columns are not converted"])];
t.assertMatch[{chunkLoad[trade;topts]~.csv.read[trade;topts]};1b;([name:"a file loaded in chunks with the inferred types matches read"])];
t.assertError[{chunkLoad[`:test/data/basic.csv;()!()]};"csv: these columns need read";([name:"the chunked load stops at columns that need read"])]

t.feature `ragged;
t.before[{nonnull:: {"j"$$[0h=type x;sum 0<count each x;sum not null x]};.csv:: use`kx.csv;rag:: `:test/data/ragged.csv;skip:: ([ragged:`skip])}];
t.assertMatch[{exec a from .csv.read rag};1 4 6 10 0N 13;([name:"ragged lines are filled with nulls by default"])];
t.assertMatch[{exec c from .csv.read rag};3 0N 8 12 0N 15;([name:"ragged lines lose their extra fields by default"])];
t.assertMatch[{exec a from .csv.read[rag;skip]};1 10 13;([name:"skip leaves out the ragged lines"])];
t.assertMatch[{nonnull .csv.read[rag;skip]`a};3;([name:"read skips the ragged lines"])];
t.assertError[{.csv.read[rag;([ragged:`error])]};"csv: 3 line(s) don't have 3 fields: line 3 has 2, line 4 has 4, line 6 has 1. Use rejects to list them, or set ragged to `skip.";([name:"error signals the ragged lines"])];
t.assertError[{.csv.read[rag;([ragged:`oops])]};"csv: ragged must be `fill, `skip or `error";([name:"bad ragged"])];
t.assertMatch[{exec line from .csv.rejects rag};3 4 6;([name:"rejects lists the ragged lines"])];
t.assertMatch[{exec row from .csv.rejects rag};1 2 4;([name:"rejects gives the rows of the ragged lines"])];
t.assertMatch[{exec text from .csv.rejects rag};("4,5";"6,7,8,9";"");([name:"rejects gives the text of the ragged lines"])];
t.assertMatch[{exec column from .csv.rejects rag};```;([name:"the ragged lines of rejects have no column"])];
t.assertMatch[{count .csv.read[rag;([ragged:`skip;nrows:3])]};1;([name:"nrows counts lines before the ragged ones are left out"])];
t.assertMatch[{exec line from .csv.rejects`:test/data/raggedq.csv};enlist 3;([name:"a delimiter inside quotes is not a field"])];
t.assertMatch[{exec text from .csv.rejects`:test/data/raggedcrlf.csv};enlist"4,5";([name:"the ragged line has no carriage return"])];
t.assertMatch[{count .csv.rejects`:test/data/crlf.csv};0;([name:"no ragged lines with CRLF line endings"])];
t.assertMatch[{count .csv.rejects`:test/data/noheader.csv};0;([name:"no ragged lines without a header"])];
t.assertError[{.csv.read[`:test/data/raggedvalue.csv;([sample:2;strict:1b])]};"csv: 1 value(s) did not parse as the type of their column: id 1. Use rejects to list them.";([name:"strict reports a value on a ragged line"])];
t.assertMatch[{count .csv.read[`:test/data/raggedvalue.csv;([sample:2;strict:1b;ragged:`skip])]};2;([name:"skip leaves out the values of ragged lines from strict"])];
t.assertMatch[{exec text from .csv.rejects[`:test/data/raggedvalue.csv;([sample:2;ragged:`skip])]};enlist"x,3.5";([name:"rejects with skip lists the ragged line, not its values"])]

t.feature `skip;
t.before[{nonnull:: {"j"$$[0h=type x;sum 0<count each x;sum not null x]};.csv:: use`kx.csv;pre:: `:test/data/preamble.csv;com:: `:test/data/comments.csv;both:: ([skipRows:2;skipFooter:2]);hash:: ([comment:"#"])}];
t.assertMatch[{.csv.read[pre;both]};([]id:1 2 3;px:1.5 2.5 3.5;qty:10 20 30);([name:"skipRows and skipFooter leave out the lines around the table"])];
t.assertMatch[{exec qtype from .csv.infer[pre;both]};"JFJ";([name:"the skipped lines don't take part in inference"])];
t.assertMatch[{count .csv.read[pre;both,([nrows:2])]};2;([name:"nrows counts from the header after skipRows"])];
t.assertMatch[{exec line from .csv.rejects[pre;([skipRows:2;sample:2])]};7 8 8;([name:"rejects counts every line of the file"])];
t.assertMatch[{.csv.read[`:test/data/footnonl.csv;([skipFooter:1])]};([]a:1 3;b:2 4);([name:"skipFooter without a newline at the end"])];
t.assertMatch[{.csv.read[`:test/data/noheader.csv;([header:0b;skipRows:1])]`col1};2+til 39;([name:"skipRows without a header"])];
t.assertError[{.csv.read[pre;([skipRows:20])]};"csv: no lines left after skipRows, skipFooter and comment";([name:"skipRows past the end"])];
t.assertError[{.csv.read[pre;([skipFooter:20])]};"csv: no lines left after skipRows, skipFooter and comment";([name:"skipFooter past the start"])];
t.assertError[{.csv.read[pre;([skipRows:-1])]};"csv: skipRows must be a non-negative long";([name:"bad skipRows"])];
t.assertError[{.csv.read[pre;([skipFooter:1.5])]};"csv: skipFooter must be a non-negative long";([name:"bad skipFooter"])];
t.assertMatch[{exec id from .csv.read[com;hash]};1 2 0N 3;([name:"comment lines are left out, before and after the header"])];
t.assertMatch[{exec qtype from .csv.infer[com;hash]};"JF";([name:"comment lines don't take part in inference"])];
t.assertMatch[{exec line from .csv.rejects[com;hash]};enlist 7;([name:"comment lines are not ragged, a blank line is"])];
t.assertMatch[{exec id from .csv.read[com;hash,([ragged:`skip])]};1 2 3;([name:"comment and ragged lines left out together"])];
t.assertError[{.csv.read[com;hash,([ragged:`error])]};"csv: 1 line(s) don't have 2 fields: line 7 has 1. Use rejects to list them, or set ragged to `skip.";([name:"ragged error with comment lines counts every line"])];
t.assertMatch[{count .csv.read[com;hash,([strict:1b])]};4;([name:"strict ignores the values of comment lines"])];
t.assertMatch[{nonnull .csv.read[com;hash,([ragged:`skip])]`id};3;([name:"read leaves out comment lines"])];
t.assertMatch[{.csv.read[`:test/data/slashes.csv;([comment:"//"])]};([]a:1 3;b:2 4);([name:"a comment prefix of two characters"])];
t.assertMatch[{.csv.read[`:test/data/commentnoheader.csv;([comment:"#";header:0b])]};([]col1:1 3;col2:2 4);([name:"comment lines before the first row without a header"])];
t.assertMatch[{.csv.read[com;([comment:"#";skipRows:1])]`id};1 2 0N 3;([name:"comment lines after skipRows"])];
t.assertError[{.csv.read[com;([comment:`x])]};"csv: comment must be a string";([name:"bad comment"])];
t.assertError[{.csv.read[com;([comment:"#\n"])]};"csv: comment can't hold a line ending";([name:"comment with a line ending"])]

t.feature `batches;
t.before[{
  .csv:: use`kx.csv;
  sizes:: 1 7 25 100000;
  / the batches that read calls the function with
  seen:: {[f;o;b]acc::();.csv.read[f;o,([batchsize:b;postProcess:{acc,::enlist x;count x}])];acc}}];
t.assertMatch[{all{.csv.read[`:test/data/basic.csv;([batchsize:x])]~.csv.read`:test/data/basic.csv}each sizes};1b;([name:"batches joined match the whole file"])];
t.assertMatch[{all{.csv.read[`:test/data/formats.csv;([rules:`extended`financial;batchsize:x])]~.csv.read[`:test/data/formats.csv;([rules:`extended`financial])]}each sizes};1b;([name:"conversions apply in batches"])];
t.assertMatch[{all{.csv.read[`:test/data/comments.csv;([comment:"#";ragged:`skip;batchsize:x])]~.csv.read[`:test/data/comments.csv;([comment:"#";ragged:`skip])]}each sizes};1b;([name:"comment lines and ragged lines are left out across batches"])];
t.assertMatch[{all{.csv.read[`:test/data/preamble.csv;([skipRows:2;skipFooter:1;batchsize:x])]~.csv.read[`:test/data/preamble.csv;([skipRows:2;skipFooter:1])]}each sizes};1b;([name:"skipRows and skipFooter apply to the file, not to each batch"])];
t.assertMatch[{all{.csv.read[`:test/data/basic.csv;([nrows:5;batchsize:x])]~.csv.read[`:test/data/basic.csv;([nrows:5])]}each sizes};1b;([name:"nrows applies in batches"])];
t.assertMatch[{all{.csv.read[`:test/data/noheader.csv;([header:0b;batchsize:x])]~.csv.read[`:test/data/noheader.csv;([header:0b])]}each sizes};1b;([name:"a file without a header loads in batches"])];
t.assertMatch[{raze[seen[`:test/data/basic.csv;()!();25]]~.csv.read`:test/data/basic.csv};1b;([name:"the function gets the batches"])];
t.assertMatch[{1<count seen[`:test/data/basic.csv;()!();25]};1b;([name:"a small batchsize makes several batches"])];
t.assertMatch[{sum .csv.read[`:test/data/basic.csv;([batchsize:25;postProcess:count])]};count .csv.read`:test/data/basic.csv;([name:"with batchsize, read returns the results of postProcess joined"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([batchsize:25;postProcess:{x where x[`id]>3}])]~select from .csv.read[`:test/data/basic.csv] where id>3};1b;([name:"a postProcess that filters keeps the rows it returns"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([batchsize:25;postProcess:{()}])]};();([name:"a postProcess that returns nothing gives an empty result"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([postProcess:{x where x[`id]>3}])]~select from .csv.read[`:test/data/basic.csv] where id>3};1b;([name:"without batchsize, postProcess applies to the whole table"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([nrows:0;postProcess:{'"called"}])]~.csv.read[`:test/data/basic.csv;([nrows:0])]};1b;([name:"postProcess is not called on the empty table of a file with no rows"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([nrows:0;batchsize:25;postProcess:{'"called"}])]~.csv.read[`:test/data/basic.csv;([nrows:0])]};1b;([name:"batches: postProcess is not called on the empty table of a file with no rows"])];
t.assertMatch[{count seen[`:test/data/basic.csv;()!();1]};count .csv.read`:test/data/basic.csv;([name:"a batchsize below a line gives a batch per line, and none for the header"])];
t.assertMatch[{count seen[`:test/data/basic.csv;()!();100000]};1;([name:"a batchsize over the file size gives one batch"])];
t.assertMatch[{sum .csv.read[`:test/data/comments.csv;([comment:"#";batchsize:1;postProcess:count])]};count .csv.read[`:test/data/comments.csv;([comment:"#"])];([name:"the rows of the function exclude comment lines"])];
t.assertMatch[{calls::0;.csv.read[`:test/data/comments.csv;([comment:"#";batchsize:1;postProcess:{calls::calls+1}])];calls};4;([name:"a comment line gets no call of its own"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([batchsize:25;postProcess:`id`price#])]~`id`price#.csv.read`:test/data/basic.csv};1b;([name:"postProcess can be a projection"])];
t.assertMatch[{.csv.read[`:test/data/basic.csv;([postProcess:count each])]~count each .csv.read`:test/data/basic.csv};1b;([name:"postProcess can be a composition"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([batchsize:0])]};"csv: batchsize must be a positive long, or null";([name:"batchsize is positive"])];
t.assertError[{.csv.read[`:test/data/basic.csv;([batchsize:1.5])]};"csv: batchsize must be a positive long, or null";([name:"batchsize is a long"])];

t.assertMatch[{calls::0;r:@[{.csv.read[`:test/data/ragged.csv;([ragged:`error;batchsize:10;postProcess:{calls::calls+1}])]};::;{x}];(calls;r like"csv: 3 line*")};(0;1b);([name:"ragged error is signalled before any batch"])];
t.assertError[{.csv.read[`:test/data/rejects.csv;([strict:1b;sample:3;frugal:1b;batchsize:1000])]};"csv: 3 value(s) did not parse as the type of their column: id 1, price 1, when 1. Use rejects to list them.";([name:"strict signals an error in a batch"])];
t.assertMatch[{f:`:test/data/EQY_US_ALL_TRADE_20260401.psv;o:([types:([Symbol:"S"]);nrows:5000]);.csv.read[f;o,([batchsize:100000])]~.csv.read[f;o]};1b;([name:"TAQ trades load the same in batches"])];

t.feature `glob;
t.before[{
  .csv:: use`kx.csv;
  all3:: ([]id:1 2 3 4 5;qty:10 20 3.5 40 50f;px:1.5 2.5 3.5 4.5 5.5);
  gopts:: ([comment:"#"])}];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts]~all3};1b;([name:"a pattern reads the files in order of name, with the types of all of them"])];
t.assertMatch[{.csv.read["test/data/glob/day?.csv";gopts]~all3};1b;([name:"? matches one character"])];
t.assertMatch[{.csv.read["test/data/glob/day[13].csv";gopts]`id};1 2 5;([name:"[] matches a set of characters"])];
t.assertMatch[{.csv.read[`$":test/data/glob/day*.csv";gopts]~all3};1b;([name:"a pattern as a file symbol"])];
t.assertMatch[{.csv.read[`$"test/data/glob/day*.csv";gopts]~all3};1b;([name:"a pattern as a plain symbol"])];
t.assertMatch[{.csv.read[`:test/data/glob/day1.csv]`id};1 2;([name:"a file name without a wildcard is a file"])];
t.assertMatch[{.csv.read[`:test/data/glob/other.csv]`x};enlist 1;([name:"files that don't match are left out"])];
t.assertMatch[{.csv.infer["test/data/glob/day*.csv";gopts]`qtype};"JFF";([name:"infer samples all the files"])];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts,([nrows:3])]`id};1 2 3;([name:"nrows counts the rows of all the files"])];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts,([nrows:0])]~0#all3};1b;([name:"nrows 0 gives the empty table"])];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts,([batchsize:1])]~all3};1b;([name:"batches over the files give the same table"])];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts,([batchsize:1;nrows:4])]`id};1 2 3 4;([name:"nrows with batches over the files"])];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts,([batchsize:1;postProcess:{select from x where id>2}])]`id};3 4 5;([name:"postProcess filters across the files"])];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts,([postProcess:count])]};5;([name:"without batchsize postProcess gets the rows of all the files"])];
t.assertMatch[{count .csv.read["test/data/glob/day*.csv";gopts]};5;([name:"the rows of a pattern"])];
t.assertError[{.csv.read["test/data/glob/nothing*.csv"]};"csv: no file matches :test/data/glob/nothing*.csv";([name:"a pattern with no match"])];
t.assertError[{.csv.read["test/data/glo?/day*.csv"]};"csv: no file matches :test/data/glo?/day*.csv";([name:"only the last part of the path is a pattern"])];
t.assertError[{.csv.peek["test/data/glob/bad_*.csv"]};"csv: :test/data/glob/bad_b.csv doesn't have the columns of :test/data/glob/bad_a.csv";([name:"peek checks the columns of the files too"])];
t.assertError[{.csv.read["test/data/glob/bad_*.csv"]};"csv: :test/data/glob/bad_b.csv doesn't have the columns of :test/data/glob/bad_a.csv";([name:"files with other columns"])];
t.assertError[{.csv.rejects["test/data/glob/day*.csv";gopts]};"csv: rejects takes one file, but the pattern matches 3";([name:"rejects takes one file"])];
t.assertMatch[{count .csv.rejects["test/data/glob/day1*.csv";gopts]};0;([name:"rejects of a pattern that matches one file"])];
t.assertMatch[{r:.csv.read["test/data/glob/day*.csv";gopts,([fileColumn:`src])];(cols r;r`src)};(`id`qty`px`src;`:test/data/glob/day1.csv`:test/data/glob/day1.csv`:test/data/glob/day2.csv`:test/data/glob/day2.csv`:test/data/glob/day3.csv);([name:"fileColumn adds a symbol column of the file of each row, after the others"])];
t.assertMatch[{r:.csv.read["test/data/glob/day*.csv";gopts,([fileColumn:`src;batchsize:1])];(cols r;type r`src;count r)};(`id`qty`px`src;11h;5);([name:"fileColumn with batches"])];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts,([fileColumn:`src;batchsize:1;postProcess:{select from x where src=`:test/data/glob/day3.csv}])]`id};enlist 5;([name:"postProcess sees the fileColumn"])];
t.assertMatch[{r:.csv.read[`:test/data/glob/day1.csv;([fileColumn:`src])];distinct r`src};enlist`:test/data/glob/day1.csv;([name:"fileColumn with a single file"])];
t.assertMatch[{type .csv.read["test/data/glob/day*.csv";gopts,([fileColumn:`src;nrows:0])]`src};11h;([name:"fileColumn on the empty table"])];
t.assertMatch[{.csv.read["test/data/glob/day*.csv";gopts]~.csv.read["test/data/glob/day*.csv";gopts,([fileColumn:`])]};1b;([name:"a null fileColumn adds nothing"])];
t.assertError[{.csv.read["test/data/glob/day*.csv";gopts,([fileColumn:`qty])]};"csv: fileColumn is the name of a column of the file: qty";([name:"fileColumn can't be the name of a column"])];
t.assertError[{.csv.read["test/data/glob/day*.csv";gopts,([fileColumn:"src"])]};"csv: fileColumn must be a symbol";([name:"fileColumn is a symbol"])];
t.assertMatch[{r:.[.csv.read;("test/data/glob/day*.csv";gopts,([glob:0b]));{x}];(10h=type r)&(r like"*glob/day[*].csv*")&not r like"csv: no file matches*"};1b;([name:"glob 0b takes the path as it is"])];
t.assertMatch[{.csv.read["test/data/glob/day1.csv";([glob:0b])]`id};1 2;([name:"glob 0b reads a file"])];
t.assertError[{.csv.read["test/data/glob/day*.csv";([glob:1i])]};"csv: glob must be a boolean";([name:"glob is a boolean"])];

t.feature `url;
t.before[{
  .csv:: use`kx.csv;
  requested:: `$();
  hmbOriginal:: .Q.hmb;
  pages:: (`$("day1.csv";"day2.csv";"rejects.csv";"day1.csv.gz"))!`$(":test/data/glob/day1.csv";":test/data/glob/day2.csv";":test/data/rejects.csv";":test/data/gzip/day1.csv.gz");
  / a server for https://data.test: pages, redirects, and 404 for the rest
  .Q.hmb:: {[url;method;body]
    requested::requested,url;
    name:`$first"?"vs last"/"vs string url;
    $[name in key pages;("HTTP/1.1 200 OK\r\ncontent-type: text/csv\r\n\r\n";"c"$read1 pages name);
      name=`old.csv;("HTTP/1.1 301 Moved Permanently\r\nLocation: https://data.test/day1.csv\r\n\r\n";"");
      name=`moved.csv;("HTTP/1.1 302 Found\r\nlocation: /day1.csv\r\n\r\n";"");
      name=`next.csv;("HTTP/1.1 302 Found\r\nLocation: day2.csv\r\n\r\n";"");
      name=`away.csv;("HTTP/1.1 302 Found\r\nLocation: //other.test/day1.csv\r\n\r\n";"");
      name=`loop.csv;("HTTP/1.1 302 Found\r\nLocation: https://data.test/loop.csv\r\n\r\n";"");
      ("HTTP/1.1 404 Not Found\r\n\r\n";"<html>")]};
  tempFiles:: {dirs:getenv each`TMPDIR`TEMP`TMP;d:first(dirs where 0<count each dirs),enlist"/tmp";n:key hsym`$d;count n where n like"csv_*.tmp"}}];
t.after[{.Q.hmb:: hmbOriginal}];
t.assertMatch[{.csv.read["https://data.test/day1.csv"]~.csv.read`:test/data/glob/day1.csv};1b;([name:"a URL is read as the file it serves"])];
t.assertMatch[{requested::`$();.csv.read["https://data.test/day1.csv"];requested};enlist`:https://data.test/day1.csv;([name:"the URL is requested once"])];
t.assertMatch[{.csv.read[`$":https://data.test/day1.csv"]~.csv.read`:test/data/glob/day1.csv};1b;([name:"a URL as a file symbol"])];
t.assertMatch[{.csv.read["http://data.test/day1.csv"]~.csv.read`:test/data/glob/day1.csv};1b;([name:"an http URL"])];
t.assertMatch[{.csv.read["https://data.test/old.csv"]~.csv.read`:test/data/glob/day1.csv};1b;([name:"a redirect to a URL is followed"])];
t.assertMatch[{.csv.read["https://data.test/moved.csv"]~.csv.read`:test/data/glob/day1.csv};1b;([name:"a redirect to a path of the same host is followed"])];
t.assertMatch[{requested::`$();.csv.read["https://data.test/moved.csv"];requested};`:https://data.test/moved.csv`:https://data.test/day1.csv;([name:"the redirect is requested"])];
t.assertMatch[{requested::`$();.csv.read["https://data.test/dir/next.csv?x=1"];requested};`$(":https://data.test/dir/next.csv?x=1";":https://data.test/dir/day2.csv");([name:"a relative redirect is resolved against the directory of the page"])];
t.assertMatch[{requested::`$();.csv.read["https://data.test/next.csv"];requested};`:https://data.test/next.csv`:https://data.test/day2.csv;([name:"a relative redirect from a page at the root"])];
t.assertMatch[{requested::`$();.csv.read["https://data.test/away.csv"];requested};`:https://data.test/away.csv`:https://other.test/day1.csv;([name:"a redirect without the scheme keeps it"])];
t.assertError[{.csv.read["https://data.test/loop.csv"]};"csv: too many redirects from :https://data.test/loop.csv";([name:"redirects that don't end"])];
t.assertError[{.csv.read["https://data.test/missing.csv"]};"csv: :https://data.test/missing.csv returned HTTP/1.1 404 Not Found";([name:"a status other than 200 is an error"])];
t.assertError[{.csv.read["https://data.test/day*.csv"]};"csv: :https://data.test/day*.csv returned HTTP/1.1 404 Not Found";([name:"a URL is not a pattern"])];
t.assertMatch[{.csv.read["https://data.test/day1.csv";([fileColumn:`src])]`src};2#`:https://data.test/day1.csv;([name:"fileColumn is the URL"])];
t.assertMatch[{.csv.read["https://data.test/day1.csv";([batchsize:1;postProcess:count])]};1 1;([name:"a URL is read in batches"])];
t.assertMatch[{.csv.read["https://data.test/day1.csv.gz"]~.csv.read`:test/data/glob/day1.csv};1b;([name:"a gzip file at a URL is unzipped"])];
t.assertMatch[{.csv.infer["https://data.test/day1.csv"]`qtype};"JJF";([name:"infer of a URL"])];
t.assertMatch[{count .csv.read["https://data.test/day1.csv"]};2;([name:"the rows of a URL"])];
t.assertMatch[{o:([sample:3;frugal:1b]);.csv.rejects["https://data.test/rejects.csv";o]~.csv.rejects[`:test/data/rejects.csv;o]};1b;([name:"rejects of a URL"])];
t.assertMatch[{0<count .csv.rejects["https://data.test/rejects.csv";([sample:3;frugal:1b])]};1b;([name:"rejects of a URL finds the values"])];
t.assertMatch[{.csv.read["https://data.test/day2.csv";([comment:"#"])]`id};3 4;([name:"the options apply to the page"])];
t.assertMatch[{n:tempFiles[];.csv.read["https://data.test/day1.csv"];tempFiles[]-n};0;([name:"the temporary file is deleted"])];
t.assertMatch[{n:tempFiles[];@[.csv.read;("https://data.test/rejects.csv";([sample:3;frugal:1b;strict:1b]));{x}];tempFiles[]-n};0;([name:"the temporary file is deleted after an error"])];

t.feature `gzip;
t.before[{
  .csv:: use`kx.csv;
  gopts:: ([comment:"#"]);
  all5:: .csv.read["test/data/glob/day*.csv";gopts];
  tempFiles:: {dirs:getenv each`TMPDIR`TEMP`TMP;d:first(dirs where 0<count each dirs),enlist"/tmp";n:key hsym`$d;count n where n like"csv_*.tmp"}}];
t.assertMatch[{.csv.read[`:test/data/gzip/day1.csv.gz]~.csv.read`:test/data/glob/day1.csv};1b;([name:"a gzip file is unzipped"])];
t.assertMatch[{.csv.read[`:test/data/gzip/data.tsv.gz]~.csv.read`:test/data/data.tsv};1b;([name:"the delimiter of a .tsv.gz file is a tab"])];
t.assertMatch[{.csv.read[`:test/data/gzip/day3.dat]~.csv.read`:test/data/glob/day3.csv};1b;([name:"gzip is found by the first bytes, not by the name"])];
t.assertMatch[{.csv.read["test/data/gzip/day?.csv*";gopts]~all5};1b;([name:"a pattern reads gzip files and plain files in order of name"])];
t.assertMatch[{.csv.read["test/data/gzip/day?.csv*";gopts,([fileColumn:`src;nrows:3])]`src};`:test/data/gzip/day1.csv.gz`:test/data/gzip/day1.csv.gz`:test/data/gzip/day2.csv;([name:"fileColumn holds the gzip file, not the temporary file"])];
t.assertMatch[{.csv.read["test/data/gzip/day?.csv*";gopts,([batchsize:1])]~all5};1b;([name:"gzip files in batches"])];
t.assertMatch[{.csv.infer[`:test/data/gzip/day1.csv.gz]`qtype};"JJF";([name:"infer of a gzip file"])];
t.assertMatch[{count .csv.rejects[`:test/data/gzip/day1.csv.gz]};0;([name:"rejects of a gzip file"])];
t.assertMatch[{n:tempFiles[];.csv.read`:test/data/gzip/day1.csv.gz;tempFiles[]-n};0;([name:"the temporary files are deleted"])];
t.assertMatch[{n:tempFiles[];@[.csv.read;enlist`:test/data/gzip/corrupt.csv.gz;{x}];tempFiles[]-n};0;([name:"the temporary files are deleted after an error"])];
t.assertMatch[{n:tempFiles[];@[.csv.read;enlist"test/data/gzipbad/*.gz";{x}];tempFiles[]-n};0;([name:"the temporary file of a file is deleted when a later file of the pattern can't be fetched"])];
t.assertError[{.csv.read`:test/data/gzip/corrupt.csv.gz};"csv: :test/data/gzip/corrupt.csv.gz isn't valid gzip: it is cut short, or has several members, which aren't supported";([name:"a gzip file that is cut short"])];
t.assertError[{.csv.read`:test/data/gzip/bzip.csv.bz2};"csv: :test/data/gzip/bzip.csv.bz2 is compressed with bzip2, which isn't supported. Use gzip";([name:"bzip2 is not supported"])];
t.assertError[{.csv.read`:test/data/gzip/archive.zip};"csv: :test/data/gzip/archive.zip is compressed with zip, which isn't supported. Use gzip";([name:"zip is not supported"])];

t.feature `formats;
t.before[{
  .csv:: use`kx.csv;
  cdf:: `:test/data/customdates.csv;
  fopts:: ([formats:`when`day`tm!("%d-%b-%Y %H:%M";"%d/%m/%Y";"%H.%M.%S.%f")])}];
t.assertMatch[{r:.csv.read[cdf;fopts];(r`id;r`when;r`day;r`tm)};(1 2 3 4;(2024.01.15D09:30:00;2024.01.16D10:45:00;0Np;2024.01.17D23:59:00);(2024.01.15;2024.01.16;0Nd;2024.01.17);(0D09:30:00.123000000;0D10:45:30.500000000;0Nn;0D23:59:59.999000000));([name:"columns with a format load as dates and times"])];
t.assertMatch[{exec qtype from .csv.infer[cdf;fopts]};"JPDN";([name:"infer gives the types of the formats"])];
t.assertMatch[{exec column from .csv.infer[cdf;fopts]where converted};`when`day`tm;([name:"columns with a format need read"])];
t.assertMatch[{exec last each rules from .csv.infer[cdf;fopts]where converted};3#2;([name:"rule 2 is the format"])];
t.assertMatch[{.csv.read[cdf;fopts,([batchsize:40])]~.csv.read[cdf;fopts]};1b;([name:"formats in batches"])];
t.assertMatch[{.csv.read[cdf;fopts,([columns:`id`day])]};([]id:1 2 3 4;day:(2024.01.15;2024.01.16;0Nd;2024.01.17));([name:"a column left out by columns keeps nothing of its format"])];
t.assertMatch[{.csv.read[cdf;([formats:(enlist`day)!enlist"%d/%m/%Y"])]`day};(2024.01.15;2024.01.16;0Nd;2024.01.17);([name:"one column with a format"])];
t.assertMatch[{select column,text from .csv.rejects[cdf;fopts]};([]column:enlist`when;text:enlist"bad");([name:"rejects lists the values that don't fit the format"])];
t.assertError[{.csv.read[cdf;fopts,([strict:1b])]};"csv: 1 value(s) did not parse as the type of their column: when 1. Use rejects to list them.";([name:"strict signals the values that don't fit the format"])];
t.assertError[{.csv.read[cdf;([formats:(enlist`nope)!enlist"%Y-%m-%d"])]};"csv: unknown column(s) in formats: nope";([name:"a format of a column the file doesn't have"])];
t.assertError[{.csv.read[cdf;([formats:(enlist`day)!enlist"%d/%m/%Y";types:(enlist`day)!enlist"S"])]};"csv: column(s) in both types and formats: day";([name:"a column in types and formats"])];
t.assertError[{.csv.read[cdf;([formats:(enlist`day)!enlist"%d/%m"])]};"csv: the format \"%d/%m\" has no year (%Y or %y)";([name:"a format without a year"])];
t.assertError[{.csv.read[cdf;([formats:(enlist`day)!enlist 5])]};"csv: formats must be a dictionary of column name to format string";([name:"formats are strings"])];

t.feature `boolchar;
t.before[{
  .csv:: use`kx.csv;
  bc:: `:test/data/boolchar.csv;
  bs:: `:test/data/boolsingle.csv;
  bopts:: ([sample:1])}];
t.assertMatch[{exec qtype from .csv.infer[bc;bopts]};"JCBC";([name:"the sample says char, boolean and char"])];
t.assertMatch[{select column,row,text from .csv.rejects[bc;bopts]};([]column:`c`c`s`b`b`b;row:20 23 20 20 21 22;text:("xyz";"true";"true";"maybe";"";"N/A"));([name:"rejects lists the chars that are longer than one character, and the text that isn't a boolean, empty or a placeholder"])];
t.assertMatch[{exec distinct qtype from .csv.rejects[bc;bopts]};"CB";([name:"the qtype of a reject is the type of its column"])];
t.assertMatch[{.csv.read[bc;bopts]`c};(20#"a"),(" ";" ";"b";" ";"a");([name:"a longer value in a char column loads as a blank char"])];
t.assertMatch[{.csv.read[bc;bopts]`b};(20#1b),(0b;0b;0b;0b;1b);([name:"any other text in a boolean column loads as 0b, and spaces around a value are dropped"])];
t.assertError[{.csv.read[bc;bopts,([strict:1b])]};"csv: 6 value(s) did not parse as the type of their column: b 3, c 2, s 1. Use rejects to list them.";([name:"strict signals the chars and booleans too"])];
t.assertMatch[{.csv.rejects[bc;bopts,([trimSpaces:1b])]~.csv.rejects[bc;bopts]};1b;([name:"trimSpaces doesn't change the rejects"])];
t.assertMatch[{exec row from .csv.rejects[bc;bopts,([nulls:("xyz";"true")])]where column=`c};`long$();([name:"a placeholder in a char column is not a reject"])];
t.assertMatch[{select row,text from .csv.rejects[bs;([sample:4])]};([]row:20 21 23;text:("true";enlist"x";""));([name:"a column of single characters that 0: reads as booleans: longer text and other characters are rejects"])];
t.assertMatch[{count .csv.rejects[`:test/data/padded.csv;([types:(enlist`side)!enlist"B"])]};5;([name:"a type of B in types checks the values"])];
t.assertMatch[{count .csv.rejects[`:test/data/basic.csv]};0;([name:"a file with valid booleans and chars has no rejects"])];

t.feature `scope;
t.before[{
  .csv:: use`kx.csv;
  rejf:: `:test/data/rejects.csv;
  tmp:: {dirs:getenv each`TMPDIR`TEMP`TMP;d:first(dirs where 0<count each dirs),enlist"/tmp";d,"/csv_scope_",string .z.i};
  / 12 files, with the one value that isn't a number in the sixth, which the ten sampled files leave out
  mkdir:: {d:tmp[];system"mkdir -p ",d;{[d;i]hsym[`$d,"/f",string[100+i],".csv"]0:("id,v";string[i],",",$[i=5;"x";string i])}[d]each til 12;d}}];
t.assertMatch[{count .csv.rejects[rejf;([sample:3;frugal:1b;nrows:2])]};0;([name:"rejects checks the rows that read loads, so nrows leaves the others out"])];
t.assertMatch[{0<count .csv.rejects[rejf;([sample:3;frugal:1b])]};1b;([name:"rejects finds them without nrows"])];
t.assertMatch[{.csv.infer[rejf;([nrows:2])]~.csv.infer[rejf]};1b;([name:"nrows doesn't limit the sample"])];
t.assertMatch[{d:mkdir[];r:(.csv.infer[d,"/f*.csv"]`qtype;.csv.infer[d,"/f*.csv";([sample:0W])]`qtype);system"rm -r ",d;r};("JJ";"J*");([name:"sample 0W reads every file of a pattern, not the ten of a sample"])];
t.assertMatch[{d:mkdir[];r:(.csv.infer[d,"/f*.csv"]`qtype)1;system"rm -r ",d;r};"J";([name:"the default sample reads ten files of a pattern"])];

t.feature `peek;
t.before[{.csv:: use`kx.csv}];
t.assertMatch[{.csv.peek[`:test/data/basic.csv;([sample:12;columns:`id`sym])]`id};`1`2`3`4`9`13`17`21`25`29`33`37;([name:"peek: the first rows and blocks of rows from evenly spaced places"])];
t.assertMatch[{cols .csv.peek[`:test/data/basic.csv;([columns:`sym`id])]};`id`sym;([name:"peek: the columns in the order of the file"])];
t.assertMatch[{count .csv.peek[`:test/data/basic.csv;([sample:0W])]};40;([name:"peek: sample 0W is every row"])];
t.assertMatch[{count .csv.peek`:test/data/basic.csv};40;([name:"peek: a file shorter than the sample"])];
t.assertMatch[{type .csv.peek[`:test/data/basic.csv;([columns:enlist`sym])]`sym};11h;([name:"peek: values are symbols"])];
t.assertMatch[{.csv.peek["test/data/glob/day*.csv";([comment:"#"])]`id};`1`2`3`4`5;([name:"peek: the files of a pattern"])];
t.assertMatch[{{count .csv.peek["test/data/glob/day*.csv";([sample:x;comment:"#"])]}each 1 2 3 4 5 6};1 2 3 4 5 5;([name:"peek: the rows of a sample are shared by the files of a pattern, up to the rows there are"])];
t.assertMatch[{{count .csv.peek["test/data/glob/day*.csv";([sample:x;comment:"#"])]}each 1 2};1 2;([name:"peek: a sample of 1 or 2 rows is taken from 1 or 2 files"])];
t.assertMatch[{.csv.peek[`:test/data/comments.csv;([comment:"#"])]`id};`1`2``3;([name:"peek: comment lines are left out"])];
t.assertMatch[{.csv.peek[`:test/data/preamble.csv;([skipRows:2;skipFooter:2])]`id};`1`2`3;([name:"peek: skipRows and skipFooter"])];
t.assertError[{.csv.peek[`:test/data/basic.csv;([columns:enlist`nope])]};"csv: unknown column(s) in columns: nope";([name:"peek: an unknown column"])];

t.feature `recipes;
t.before[{
  .csv:: use`kx.csv;
  trade:: `:test/data/EQY_US_ALL_TRADE_20260401.psv;
  ropts:: ([rules:`extended;types:([Symbol:"S"]);columns:`Time`Exchange`Symbol`TradeVolume`TradePrice]);
  tmpdir:: {dirs:getenv each`TMPDIR`TEMP`TMP;d:first(dirs where 0<count each dirs),enlist"/tmp";d,"/csv_recipes_",string .z.i}}];
t.assertMatch[{
  d:tmpdir[];
  db::hsym`$d;
  part::` sv db,`2026.04.01`trade;
  calls::0;
  toDisk:{[x]calls::calls+1;(` sv part,`)upsert .Q.en[db;x];()};
  r:.csv.read[trade;ropts,([batchsize:1000;postProcess:toDisk])];
  `Symbol xasc part;
  @[part;`Symbol;`p#];
  res:(r;1<calls;count get part,`Time;attr get part,`Symbol);
  system"rm -r ",d;res};(();1b;33;`p);([name:"recipe: the batches are saved to a partition, sorted and parted"])];
t.assertMatch[{
  d:tmpdir[];
  @[`.;`tr;:;.csv.read[trade;ropts]];
  ns:system"d";
  system"d .";
  .Q.dpft[hsym`$d;2026.04.01;`Symbol;`tr];
  system"d ",string ns;
  res:(count get hsym`$d,"/2026.04.01/tr/Time";attr get hsym`$d,"/2026.04.01/tr/Symbol");
  system"rm -r ",d;delete tr from `.;res};(33;`p);([name:"recipe: a table is saved with .Q.dpft"])];
t.assertMatch[{
  sent::();
  .csv.read[trade;ropts,([batchsize:1000;postProcess:{sent::sent,enlist x;()}])];
  ((1<count sent);(raze sent)~.csv.read[trade;ropts])};(1b;1b);([name:"recipe: the batches that are published are the rows of the file"])];

\l test/util.q
\l test/network.q
\l test/numeric.q
\l test/temporal.q
\l test/financial.q

report: t.getReport[];
params:.Q.opt .z.x;
if[`junitPath in key params;
    r: t.junitReport report;
    h:hsym first `$params`junitPath;
    h 0: r;
  ]

failed: select from report where status <> `pass;
if[0<count failed;
  -1"\n\nTest failed!\n";
  0N!failed;
  exit 1;
  ];

exit 0;
