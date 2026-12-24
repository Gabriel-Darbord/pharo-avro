"
I say which packages Avro has, and what they need.

- Core: reading and writing Avro.
- Tests: the tests, which read their data in the clone.
- Comparison: the test that compares Avro with two Python packages. It is skipped without their files.

Without a group, I load Core.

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
			spec
				package: 'Avro';
				package: 'Avro-Tests' with: [ spec requires: #( 'Avro' ) ];
				package: 'Avro-Comparison' with: [ spec requires: #( 'Avro-Tests' ) ].
			spec
				group: 'Core' with: #( 'Avro' );
				group: 'Tests' with: #( 'Avro-Tests' );
				group: 'Comparison' with: #( 'Avro-Comparison' );
				group: 'default' with: #( 'Core' ) ]
]
