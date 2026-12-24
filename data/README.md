# Test data

The tests read these files. They are not part of the library, and loading the library does not load them.

| Directory | What it has | Where it comes from |
| --- | --- | --- |
| `avro-1.12.2/` | the shared test data of Avro: canonical forms, fingerprints, files, schemas and a message | [`share/test`](https://github.com/apache/avro/tree/release-1.12.2/share/test) of Apache Avro, release 1.12.2 |
| `avro-main/` | inputs that every reader must refuse, and the weather file with two more codecs | [`share/test`](https://github.com/apache/avro/tree/c5724efd903f9b2a30bb5236f5353f942d7ac1f2/share/test) of Apache Avro, commit `c5724efd`, because no release has them yet |
| `python/cases.json` | the cases in the tests of the Python package `avro` 1.12.2 | made by `python/extract_cases.py`, which runs those tests and writes down each call |
| `python/exceptions.json` | the cases that differ here on purpose, each with its reason | written by hand |
| `python/silent.json` | the tests of the Python package that give no case, each with the reason | written by hand |

The files of `avro-1.12.2/` and `avro-main/` are unchanged. They, and the cases of `python/cases.json`, are under the Apache License 2.0: see [LICENSE.txt](LICENSE.txt) and [NOTICE.txt](NOTICE.txt).
