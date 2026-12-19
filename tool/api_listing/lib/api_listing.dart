/// Lists the public API of a package of this workspace and holds it to the
/// reviewed snapshot files under the package's `test/api/`.
///
/// A package's `test/public_api_test.dart` calls `listApi` once and checks
/// the listing's `api`, `names` and `leaks` with `checkSnapshot` and
/// `checkAllowlist`, and expects `privateParameters` to be empty.
///
/// A clash test holds the package's names apart from the libraries an app
/// imports beside it: `listNeighbourNames` resolves those libraries at pinned
/// versions into a names snapshot, which the test reads with
/// `readNameSections`.
library;

export 'src/diff.dart' show lineDiff;
export 'src/doc_samples.dart'
    show DocSampleReport, analyzeDocSamples, docSampleAssumptions;
export 'src/listing.dart' show ApiListing, listApi;
export 'src/neighbour_names.dart'
    show
        NameSection,
        exportedNames,
        listNeighbourNames,
        readNameSections,
        writeNameSections;
export 'src/package.dart' show flutterRootOf;
export 'src/snapshot.dart'
    show checkAllowlist, checkSnapshot, regenerateCommand, updateRequested;
