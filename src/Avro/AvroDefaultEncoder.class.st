"
I turn the default of a field into bytes. The default is JSON too, but a value of a union has no name in it: the first branch that fits is meant. A field that is missing in the default of a record takes its own default.

A small schema can describe enormous defaults this way, so I stop after a million values, or 16 megabytes. I count all that I wrote since I was made: one of me writes all defaults of a schema.

```
AvroDefaultEncoder new
	encodeJson: 'Ada' as: (AvroSchema fromString: '[""null"",""string""]');
	contents
```
"
Class {
	#name : 'AvroDefaultEncoder',
	#superclass : 'AvroJsonDataEncoder',
	#instVars : [
		'steps',
		'finishedSize'
	],
	#category : 'Avro-Binary',
	#package : 'Avro',
	#tag : 'Binary'
}

{ #category : 'encoding' }
AvroDefaultEncoder >> encodeJson: aJsonValue as: aSchema [

	steps := steps + 1.
	(steps > 1000000 or: [ finishedSize + position > 16r1000000 ]) ifTrue: [
		^ AvroDefaultTooLarge signal: 'the defaults of the schema have more than a million values, or 16 megabytes' ].
	^ super encodeJson: aJsonValue as: aSchema
]

{ #category : 'encoding' }
AvroDefaultEncoder >> encodeJson: aJsonValue asUnion: aUnionSchema [
	"Take the first branch that fits, and undo what the others wrote."

	| startSize startDepth |
	startSize := position.
	startDepth := depth.
	aUnionSchema branches withIndexDo: [ :branch :index |
			[
				self writeLong: index - 1.
				self encodeJson: aJsonValue as: branch.
				^ self ]
				on: AvroSchemaError
				do: [ :error |
						position := startSize.
						depth := startDepth ] ].
	^ self fail: aJsonValue isNot: 'a value of any type of the union'
]

{ #category : 'encoding' }
AvroDefaultEncoder >> encodeMissingField: aField [

	aField hasDefault ifFalse: [ ^ super encodeMissingField: aField ].
	self encodeJson: aField default as: aField type
]

{ #category : 'error handling' }
AvroDefaultEncoder >> errorClass [

	^ AvroSchemaError
]

{ #category : 'initialization' }
AvroDefaultEncoder >> initialize [

	super initialize.
	steps := 0.
	finishedSize := 0
]

{ #category : 'initialization' }
AvroDefaultEncoder >> reset [
	"Begin the next default. The bytes of those before still count, because their fields keep them."

	finishedSize := finishedSize + position.
	super reset
]
