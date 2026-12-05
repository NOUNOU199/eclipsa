# Engine execution evidence

Final pytest result: **102 tests, 0 failures, 0 errors, 0 skipped**, 116.00 seconds. Full console output: verification_pytest.txt; machine-readable cases: pytest_results.xml.

Notebook execution: **IMPLEMENTED_AND_TESTED**, 7 actual executed code cells. Counts [1, 2, 3, 4, 5, 6, 7]; output block counts [1, 1, 2, 2, 1, 2, 1]. Execution method: Jupyter in-process kernel. The executed file was reopened and inspected, not just created. No cell error outputs were present. Tests also verify real stream/expression capture and that an intentional failed cell saves its traceback and records BLOCKED in an isolated test runtime.

All four independent CLI commands, complete demo and no-feasible case ran after the final changes. Exact commands and exit codes are in execution_evidence.json; individual stdout/stderr logs are verification_*.txt. Every recorded process exited 0. JSON outputs were parsed through the shared contracts and inspected.

Independent reference: Skyfield + JPL DE421 packaged by skyfield-data; no network. Sixteen body/site/date comparisons: Sun, Moon, Mars and a fixed ICRS star at four 2025 seasons/latitudes. Maximum position discrepancy **10.659994 arcsec**, documented test tolerance 180 arcsec. Independent fixed-star geometric rise/set differences **[0.028614, 0.007992] seconds**, tolerance 60 seconds. Maximum illuminated-Moon fraction difference 0.000064076. Matched site, UTC→TT/UT1 handling, topocentric apparent vacuum geometry, no limb radius or refraction. Detailed case results: astronomy_reference_validation.json. These sampled checks do not establish universal scientific accuracy.

Warnings retained in the test log: packaged Skyfield ancillary finals2000A expiry (not loaded by this builtin-timescale reference), and its NumPy dtype deprecation. The first expanded suite had 78 passing tests; later typed-condition, physical-number, notebook, gust-policy and boundary tests increased the count shown above.

Preservation: 119 recorded readable original files unchanged; zero changed/deleted/new files in model projects. Four pre-existing inaccessible temporary directories were not inspected or changed. Git index: 0 staged files; no raw VIIRS data, credentials or runtime temporary files staged. No staging/commit/push/history operations occurred.
