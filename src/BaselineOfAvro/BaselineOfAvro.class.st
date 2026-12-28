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
				groups: spec ]
]

{ #category : 'baselines' }
BaselineOfAvro >> groups: spec [

	spec
		group: 'Core' with: #( 'Avro' );
		group: 'Inspector' with: #( 'Core' 'Avro-Inspector' );
		group: 'Zstandard' with: #( 'Core' 'Avro-Zstandard' );
		group: 'Compression' with: #( 'Core' 'PharoCompression' );
		group: 'Registry' with: #( 'Core' 'Avro-Registry' );
		group: 'Tests' with: #( 'Inspector' 'Avro-Tests' );
		group: 'Zstandard-Tests' with: #( 'Zstandard' 'Avro-Zstandard-Tests' );
		group: 'Compression-Tests' with: #( 'Compression' 'Tests' 'Avro-Compression-Tests' );
		group: 'Registry-Tests' with: #( 'Registry' 'Tests' 'Avro-Registry-Tests' );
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
		package: 'Avro-Compression-Tests' with: [ spec requires: #( 'PharoCompression' 'Avro-Tests' ) ];
		package: 'Avro-Registry-Tests' with: [ spec requires: #( 'Avro-Registry' 'Avro-Tests' ) ];
		package: 'Avro-Comparison' with: [ spec requires: #( 'Avro-Tests' ) ]
]

{ #category : 'baselines' }
BaselineOfAvro >> projects: spec [
	"The client of a registry needs the TLS of HTTP2. The codecs of PharoCompression need Avro themselves, in an older version: the one that is being loaded stays."

	spec
		baseline: 'LibZstd'
		with: [ spec repository: 'github://Gabriel-Darbord/pharo-zstd:8694275a502cd8f2222bea820dc93183b50d9f9b/src' ];
		baseline: 'PharoCompression' with: [
				spec
					repository: 'github://Gabriel-Darbord/pharo-compression:af60bf2ebb3fdea65c91c2622f8a60ff315cfc0c/src';
					loads: 'avro' ];
		baseline: 'HTTP2' with: [
			spec
				repository: 'github://Gabriel-Darbord/pharo-http2:363aba731fe6a1ccee571614ea34c09fcf082b09/src';
				loads: 'HTTP2-TLS' ]
]
