"
I say which packages Avro has, and what they need.

- Core: reading and writing Avro. It needs nothing but Pharo.
- Inspector: Core, and what the inspector shows of schemas and files.
- Zstandard: Core, and the codec zstandard. It loads LibZstd, which calls the C library libzstd.
- Compression: Core, and the codecs snappy, bzip2 and xz. It loads PharoCompression, which is written in Pharo.
- Registry: Core, and the client of a schema registry. It loads HTTP2, which calls OpenSSL for connections with TLS.
- Tests: the tests, which read their data in the clone.
- Zstandard-Tests: the tests of the codec zstandard.
- Compression-Tests: the tests of the codecs snappy, bzip2 and xz.
- Registry-Tests: the tests of the client of a registry. They need no registry.
- Registry-Checks: the checks with real registries, a real broker of Kafka and Confluent's client for Python. They need Docker.
- Comparison: what compares Avro with two Python packages. Its test is skipped without their files.

Without a group, I load Inspector.

```smalltalk
Metacello new
	baseline: 'Avro';
	repository: 'github://Gabriel-Darbord/pharo-avro:main/src';
	load
```

"
Class {
	#name : 'BaselineOfAvro',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfAvro',
	#package : 'BaselineOfAvro'
}

{ #category : 'baselines' }
BaselineOfAvro >> baseline: spec [

	<baseline>
	spec for: #common do: [
			self
				projects: spec;
				packages: spec;
				packagesOfCompression: spec;
				groups: spec ]
]

{ #category : 'baselines' }
BaselineOfAvro >> groups: spec [

	spec
		group: 'Core' with: #( 'Avro' );
		group: 'Inspector' with: #( 'Core' 'Avro-Inspector' );
		group: 'Zstandard' with: #( 'Core' 'Avro-Zstandard' );
		group: 'Compression' with: #( 'Core' 'PharoCompression-Avro' );
		group: 'Registry' with: #( 'Core' 'Avro-Registry' );
		group: 'Tests' with: #( 'Inspector' 'Avro-Tests' );
		group: 'Zstandard-Tests' with: #( 'Zstandard' 'Avro-Zstandard-Tests' );
		group: 'Compression-Tests' with: #( 'Compression' 'Tests' 'Avro-Compression-Tests' );
		group: 'Registry-Tests' with: #( 'Registry' 'Tests' 'Avro-Registry-Tests' );
		group: 'Registry-Checks' with: #( 'Registry-Tests' 'Avro-Registry-Checks' );
		group: 'Comparison' with: #( 'Tests' 'Avro-Comparison' );
		group: 'default' with: #( 'Inspector' )
]

{ #category : 'baselines' }
BaselineOfAvro >> packages: spec [

	spec
		package: 'Avro';
		package: 'Avro-Inspector' with: [ spec requires: #( 'Avro' ) ];
		package: 'Avro-Zstandard' with: [ spec requires: #( 'Avro' 'LibZstd' ) ];
		package: 'Avro-Registry' with: [ spec requires: #( 'Avro' 'HTTP2' ) ];
		package: 'Avro-Tests' with: [ spec requires: #( 'Avro' 'Avro-Inspector' ) ];
		package: 'Avro-Zstandard-Tests' with: [ spec requires: #( 'Avro-Zstandard' 'Avro-Tests' ) ];
		package: 'Avro-Compression-Tests' with: [ spec requires: #( 'PharoCompression-Avro' 'Avro-Tests' ) ];
		package: 'Avro-Registry-Tests' with: [ spec requires: #( 'Avro-Registry' 'Avro-Tests' ) ];
		package: 'Avro-Registry-Checks' with: [ spec requires: #( 'Avro-Registry' 'Avro-Tests' 'Kafka' 'Testcontainers' ) ];
		package: 'Avro-Comparison' with: [ spec requires: #( 'Avro-Tests' ) ]
]

{ #category : 'baselines' }
BaselineOfAvro >> packagesOfCompression: spec [
	"The codecs snappy, bzip2 and xz are in the group avro of PharoCompression. That group needs Avro itself, and Pharo 15 refuses two projects that need each other. So I take its one package, and ask the project only for the formats."

	spec
		baseline: 'PharoCompression' with: [
				spec
					repository: self repositoryOfCompression;
					loads: #( 'snappy' 'bzip2' 'xz' ) ];
		package: 'PharoCompression-Avro' with: [
			spec
				repository: self repositoryOfCompression;
				requires: #( 'Avro' 'PharoCompression' ) ]
]

{ #category : 'baselines' }
BaselineOfAvro >> projects: spec [
	"The client of a registry needs the TLS of HTTP2."

	spec
		baseline: 'LibZstd'
		with: [ spec repository: 'github://Gabriel-Darbord/pharo-zstd:8694275a502cd8f2222bea820dc93183b50d9f9b/src' ];
		baseline: 'HTTP2' with: [
				spec
					repository: 'github://Gabriel-Darbord/pharo-http2:363aba731fe6a1ccee571614ea34c09fcf082b09/src';
					loads: 'HTTP2-TLS' ];
		baseline: 'Kafka' with: [
			spec
				repository: 'github://Gabriel-Darbord/pharo-kafka-client:5b00278f64eff0a1bf769a16cca258f49e1d7ca2/src';
				loads: 'Core' ];
		baseline: 'Testcontainers'
		with: [ spec repository: 'github://Gabriel-Darbord/pharo-testcontainers:530715879cad23fa812eff8b59bade5914c63c5e/src' ]
]

{ #category : 'accessing' }
BaselineOfAvro >> repositoryOfCompression [

	^ 'github://Gabriel-Darbord/pharo-compression:af60bf2ebb3fdea65c91c2622f8a60ff315cfc0c/src'
]
