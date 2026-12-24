"
I say which packages Avro has, and what they need.

- Core: reading and writing Avro. It needs nothing but Pharo.
- Inspector: Core, and what the inspector shows of schemas and files.
- Zstandard: Core, and the codec zstandard. It loads LibZstd, which calls the C library libzstd.
- Tests: the tests, which read their data in the clone.
- Zstandard-Tests: the tests of the codec zstandard.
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
		group: 'Tests' with: #( 'Inspector' 'Avro-Tests' );
		group: 'Zstandard-Tests' with: #( 'Zstandard' 'Avro-Zstandard-Tests' );
		group: 'Comparison' with: #( 'Tests' 'Avro-Comparison' );
		group: 'default' with: #( 'Inspector' )
]

{ #category : 'baselines' }
BaselineOfAvro >> packages: spec [

	spec
		package: 'Avro';
		package: 'Avro-Inspector' with: [ spec requires: #( 'Avro' ) ];
		package: 'Avro-Zstandard' with: [ spec requires: #( 'Avro' 'LibZstd' ) ];
		package: 'Avro-Tests' with: [ spec requires: #( 'Avro' 'Avro-Inspector' ) ];
		package: 'Avro-Zstandard-Tests' with: [ spec requires: #( 'Avro-Zstandard' 'Avro-Tests' ) ];
		package: 'Avro-Comparison' with: [ spec requires: #( 'Avro-Tests' ) ]
]

{ #category : 'baselines' }
BaselineOfAvro >> projects: spec [

	spec
		baseline: 'LibZstd'
		with: [ spec repository: 'github://Gabriel-Darbord/pharo-zstd:8694275a502cd8f2222bea820dc93183b50d9f9b/src' ]
]
