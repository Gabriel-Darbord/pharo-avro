"
I say which packages Avro has, and what they need.

- Core: reading and writing Avro.
- Tests: the tests, which read their data in the clone.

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
				package: 'Avro-Tests' with: [ spec requires: #( 'Avro' ) ].
			spec
				group: 'Core' with: #( 'Avro' );
				group: 'Tests' with: #( 'Avro-Tests' );
				group: 'default' with: #( 'Core' ) ]
]
