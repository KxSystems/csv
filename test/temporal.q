t:use`kx.test;

t.feature `kx.csv.temporal;
t.before[{tmp:: use`kx.csv.temporal}];
t.assertMatch[{tmp.toUtcs("2024-01-15T09:30:00+05:30";"2024-01-15T09:30:00";"2024-01-15T09:30:00Z")};(2024.01.15D04:00:00;0Np;2024.01.15D09:30:00);([name:"ISO 8601 timestamps with a time zone"])];
t.assertMatch[{tmp.toUtcs("2024-01-15T09:30:00+14:00";"2024-01-15T09:30:00-14:00";"2024-01-15T09:30:00+0530")};(2024.01.14D19:30:00;2024.01.15D23:30:00;2024.01.15D04:00:00);([name:"offsets up to 14:00 either way"])];
t.assertMatch[{tmp.toUtcs("2024-01-15T09:30:00+99:99";"2024-01-15T09:30:00+24:00";"2024-01-15T09:30:00+05:60";"2024-01-15T09:30:00+14:01";"2024-01-15T09:30:00-1500";"2024-01-15T09:30:00-00:60")};6#0Np;([name:"invalid offsets are null"])];
t.assertMatch[{tmp.isZoned("2024-01-15T09:30:00Z";"2024-01-15T09:30:00+05:60")};0b;([name:"an invalid offset is not a zoned timestamp"])];
t.assertMatch[{tmp.toEpoch enlist"1705311000"};enlist 2024.01.15D09:30:00;([name:"Unix epoch"])];
t.assertMatch[{tmp.toDate[`mdy;"1/15/2024"]};2024.01.15;([name:"date with the year last"])];
t.assertMatch[{tmp.toTime12 each("9:30:00 AM";"12:00 PM";enlist"x")};(09:30:00.000;12:00:00.000;0Nt);([name:"12-hour times"])];
t.assertMatch[{tmp.toDateTimes[`mdy;0b;enlist"1/15/2024 9:30:00 AM"]~tmp.toDateTimes[`mdy;1b;enlist"1/15/2024 9:30:00 AM"]};1b;([name:"date-times, once per distinct value or not"])];
t.assertError[{tmp.toDate["mdy";"1/15/2024"]};"type";([name:"typed: the date order is a symbol"])];
t.assertMatch[{tmp.areTimes12()};1b;([name:"typed: an empty list of strings is accepted"])]
t.assertMatch[{tmp.formatType each("%d-%b-%Y";"%H:%M";"%H:%M:%S.%f";"%Y%m%d %H%M%S";"%I:%M %p")};"DTNPT";([name:"formats: the type of each kind of format"])];
t.assertMatch[{tmp.toFormat["%d-%b-%Y %H:%M";("15-Jan-2024 09:30";"15-JAN-2024 23:59")]};2024.01.15D09:30:00 2024.01.15D23:59:00;([name:"formats: a month abbreviation in any case"])];
t.assertMatch[{tmp.toFormat["%d/%m/%Y";("15/01/2024";"5/1/2024";"31/04/2024";"x/1/2024";"")]};(2024.01.15;2024.01.05),3#0Nd;([name:"formats: 1-digit days and months, a day the month doesn't have, other text and empty"])];
t.assertMatch[{tmp.toFormat["%Y%m%d %H%M%S%f";("20240115 093000123456789";"20240115 093000123456788")]};2024.01.15D09:30:00.123456789 2024.01.15D09:30:00.123456788;([name:"formats: fixed-width values with nanoseconds"])];
t.assertMatch[{tmp.toFormat["%I:%M %p";("09:30 AM";"12:00 PM";"12:00 AM";"1:05 pm";"13:00 AM")]};(09:30:00.000;12:00:00.000;00:00:00.000;13:05:00.000;0Nt);([name:"formats: 12-hour times"])];
t.assertMatch[{tmp.toFormat["%B %d, %Y";("January 5, 2024";"Sep 30, 1999")]};2024.01.05 1999.09.30;([name:"formats: month names by their first three letters"])];
t.assertMatch[{tmp.toFormat["%y-%m-%d";("24-01-15";"99-12-31";"70-01-01";"69-01-01")]};2024.01.15 1999.12.31 1970.01.01 2069.01.01;([name:"formats: 2-digit years, 70 to 99 are 19yy"])];
t.assertMatch[{tmp.toFormat["%H.%M.%S.%f";("09.30.00.123";"09.30.00.5")]};0D09:30:00.123000000 0D09:30:00.500000000;([name:"formats: a fraction of any length is a fraction of a second"])];
t.assertMatch[{tmp.toFormat["%Y-%m";("2024-01";"2024-1";"2024-13")]};(2024.01.01;2024.01.01;0Nd);([name:"formats: a month without a day is the first"])];
t.assertMatch[{tmp.toFormat["100%% %Y.%m.%d";enlist"100% 2024.01.15"]};enlist 2024.01.15;([name:"formats: %% is a percent sign"])];
t.assertMatch[{tmp.toFormat["%Y-%m-%d";()]};`date$();([name:"formats: no strings"])];
t.assertMatch[{tmp.toFormat["%Y-%m-%d %H";("2024-01-15 25";"2024-01-15 07")]};0Np,2024.01.15D07:00:00;([name:"formats: an hour out of range"])];
t.assertMatch[{a:tmp.toFormat["%Y.%m.%d %H:%M:%S.%f";s:("2024.01.15 09:30:00.123456789";"2024.01.16 10:45:30.000000001")];b:tmp.toFormat["%Y.%m.%d %H:%M:%S.%f";s,enlist"2024.1.5 1:2:3.5"];a~-1_b};1b;([name:"formats: the fixed-width way and the one-by-one way agree"])];
t.assertError[{tmp.toFormat["%Y-%m-%d %q";enlist"xyz"]};"csv: unknown format code %q";([name:"formats: an unknown code"])];
t.assertError[{tmp.toFormat["%d-%m";enlist"xyz"]};"csv: the format \"%d-%m\" has no year (%Y or %y)";([name:"formats: a date without a year"])];
t.assertError[{tmp.toFormat["%Y";enlist"xyz"]};"csv: the format \"%Y\" has no month (%m, %b or %B)";([name:"formats: a year without a month"])];
t.assertError[{tmp.toFormat["%I:%M";enlist"xyz"]};"csv: the format \"%I:%M\" has %I but no %p for AM or PM";([name:"formats: %I without %p"])];
t.assertError[{tmp.toFormat["%M:%S";enlist"xyz"]};"csv: the format \"%M:%S\" has no hour (%H or %I)";([name:"formats: minutes without an hour"])];
t.assertError[{tmp.toFormat["abc";enlist"xyz"]};"csv: the format \"abc\" has no date or time code";([name:"formats: no code"])];
t.assertError[{tmp.toFormat["%Y %Y-%m";enlist"xyz"]};"csv: the format \"%Y %Y-%m\" has a code twice";([name:"formats: a code twice"])];
t.assertError[{tmp.toFormat[enlist"%Y-%m-%d";enlist"xyz"]};"type";([name:"typed: the format is a string"])];
t.assertMatch[{key tmp.defaults};enlist`formats;([name:"formats: the options of the submodule"])];
t.assertMatch[{tmp.check[tmp.defaults]~tmp.defaults};1b;([name:"formats: check accepts the defaults"])];
t.assertError[{tmp.check([formats:`d!enlist 5])};"csv: formats must be a dictionary of column name to format string";([name:"formats: check wants strings"])]

