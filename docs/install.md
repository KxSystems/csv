# csv kdb-x installation

[`csv`](../csv) is written as a module, under KDB-X's module framework. Though modules can be loaded from anywhere if added to your `$QPATH`, we recommend installing under a `kx` folder within your `$QPATH`. This is to avoid name clashes with other user defined modules, as well as providing a name for other KX modules to cross reference each other.

The module is written in q only, so there is nothing to compile.

## Install module with qmamba

qmamba is a package manager for kdb-x. It is currently available in a private preview capacity. You are welcome to try it and provide feedback.
Follow the install instructions for [qmamba](https://github.com/KxSystems/qmamba/blob/main/README.md#installation).

```q
qmamba:use`kx.qmamba
qmamba.create "myenv"
qmamba.activate "myenv"
qmamba.install ([SPECS:enlist "q-kx-csv";CHANNEL:enlist "kx"])
.csv:use`kx.csv
```

## Installing a Release

It is recommended that a user install this module through a release.

Download a release and then unzip to your module directory. The following example assumes the default install location for KDB-X.

```bash
unzip csv.zip -d ~/.kx/mod
```

## Installing from Source

```bash
git clone https://github.com/KxSystems/csv.git
cd csv
```

Copy the `csv` folder into your module directory, under `kx`. The following example assumes the default install location for KDB-X.

```bash
mkdir -p ~/.kx/mod/kx
cp -r csv ~/.kx/mod/kx/
```

## Next Steps

Now you can import the module.

If you are using qmamba, you'll first need to activate the environment you installed the module in

```q
qmamba:use`kx.qmamba
qmamba.activate "myenv"
```

Load the module

```q
q).csv:use`kx.csv
q).csv.read `:data.csv
```

!!! note "`csv` is a reserved word"

    `csv` is a reserved keyword in q, so it can't be used as a name. Load the module into the `.csv` namespace as above, which also keeps the `.csv.read` spelling of `csvutil.q`, or use any other name, such as `` c:use`kx.csv ``.

You're ready to check out the [reference](reference.md) to get started, or [run the tests](#running-the-tests) to check your install.

## Running the tests

[`test.q`](../test.q) loads the module with `use` and checks `read`, `infer`, `peek` and `rejects` against the files in [`test/data`](../test/data). Besides small generated files, these include NYSE TAQ master, trade and quote samples from the [taq module](https://github.com/KxSystems/taq/tree/main/test/data/bysym) (the quote file joins its `SPLITS_US_ALL_BBO_Y` and `_Z` files), and a results file from [NYSETAQBenchmarks](https://github.com/KxSystems/NYSETAQBenchmarks/blob/main/results/inmemory/large/20260903_1904/results.psv). The tests rely on the `kx.test` unit-testing module, so install that first.

If you are using qmamba, install it into your active environment:

```q
qmamba:use`kx.qmamba
qmamba.activate "myenv"
qmamba.install ([SPECS:enlist "q-kx-unit-test";CHANNEL:enlist "kx"])
```

Run `test.q` from the folder that contains it, because the tests open their data files by relative path:

```bash
q test.q
```

To test your working copy without copying it into your module directory, stage it in an `out` folder with `make install` and put that folder on `QPATH`:

```bash
make install
QPATH="$PWD/out:$HOME/.kx/mod" q test.q
```

Setting `QPATH` replaces the default module search path, and q searches it in order. List `out` first so the tests load your working copy, and list the directory where `kx.test` is installed (here, the default module directory) so q can still find it. `make clean` removes the `out` folder.

When every assertion passes, the report shows a `status` of `pass` for each one and q exits with code 0. If any assertion fails, q prints the failing rows and exits with code 1.

To also write a JUnit XML report, for example for a CI system, pass `-junitPath`:

```bash
q test.q -junitPath report.xml
```
