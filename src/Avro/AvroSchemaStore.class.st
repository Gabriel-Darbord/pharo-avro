"
I read messages that hold one value and do not hold its schema: they only name it. I know the schemas, and find the right one.

There are two forms, and decode: sees from the first byte which one it has.

- The single object of the specification begins with the fingerprint of the schema: C3 01, the eight bytes of the fingerprint, the value.
- The frame that schema registries put before the messages of Kafka has the number of the schema in the registry: 00, the number in four bytes with the highest first, the value. When the schema is bytes and nothing else, the value has no length before it.

```
| schema store message |
schema := AvroSchema fromString: '""string""'.
store := AvroSchemaStore new.
store add: schema.
store at: 42 put: schema.
message := schema encodeMessage: 'Ada'.
store decode: message.
store decode: (schema encodeFramed: 'Ada' id: 42)
```

I do not ask a registry myself: AvroSchemaRegistry does, in the group Registry. Say with ifAbsent: how else to get a schema that I do not have: the block has the fingerprint or the number, and answers the schema or nil. I keep what it answers.

With decode:as: and decode:mapper: the values become those of your own schema or class, whatever schema the message has.

Many processes can use me at the same time. The block of ifAbsent: can then be evaluated by more than one of them.
"
Class {
	#name : 'AvroSchemaStore',
	#superclass : 'Object',
	#instVars : [
		'schemas',
		'readers',
		'absentBlock',
		'mutex'
	],
	#category : 'Avro-Messages',
	#package : 'Avro',
	#tag : 'Messages'
}

{ #category : 'accessing' }
AvroSchemaStore class >> marker [
	"The first two bytes of a single object: C3, and the version of the format."

	^ #[ 195 1 ]
]

{ #category : 'adding' }
AvroSchemaStore >> add: aSchema [
	"Keep a schema under its fingerprint."

	^ self at: aSchema fingerprintBytes put: aSchema
]

{ #category : 'adding' }
AvroSchemaStore >> at: anInteger put: aSchema [
	"Keep a schema under the number that a registry gave to it."

	^ mutex critical: [ schemas at: anInteger put: aSchema ]
]

{ #category : 'reading' }
AvroSchemaStore >> decode: aMessage [
	"Answer the value of a message, with the schema that it was written with."

	^ self decode: aMessage with: AvroDecoder new as: nil
]

{ #category : 'reading' }
AvroSchemaStore >> decode: aMessage as: aSchema [
	"Answer the value of a message as one of the schema."

	^ self decode: aMessage with: AvroDecoder new as: aSchema
]

{ #category : 'reading' }
AvroSchemaStore >> decode: aMessage mapper: aMapper [
	"Answer the value of a message as an object of the classes that the AvroMapper has."

	^ self decode: aMessage with: aMapper decoder as: aMapper schema
]

{ #category : 'private' }
AvroSchemaStore >> decode: aMessage with: aDecoder as: aSchemaOrNil [
	"Without a schema of the reader, the value is one of the schema of the message."

	| writer reader value |
	writer := self schemaOf: aMessage.
	reader := aSchemaOrNil ifNil: [ writer ] ifNotNil: [ self readerOf: writer for: aSchemaOrNil ].
	aMessage first = 0
		ifTrue: [ writer startFrame: aMessage with: aDecoder ]
		ifFalse: [ aDecoder on: aMessage from: 11 to: aMessage size ].
	value := aDecoder decode: reader.
	aDecoder checkAtEnd.
	^ value
]

{ #category : 'private' }
AvroSchemaStore >> failWith: aReason [

	^ AvroDecodeError signal: aReason at: nil
]

{ #category : 'adding' }
AvroSchemaStore >> ifAbsent: aBlock [
	"Say how to get a schema that I do not have. The block has the eight bytes of its fingerprint or its number, and answers an AvroSchema or nil."

	absentBlock := aBlock
]

{ #category : 'initialization' }
AvroSchemaStore >> initialize [

	super initialize.
	mutex := Mutex new.
	schemas := Dictionary new.
	readers := IdentityDictionary new.
	absentBlock := [ :key | nil ]
]

{ #category : 'private' }
AvroSchemaStore >> keyOf: aMessage [
	"Answer the fingerprint or the number in the header."

	(aMessage beginsWith: self class marker) ifTrue: [
			aMessage size < 10 ifTrue: [ ^ self failWith: 'the message ends in its header' ].
			^ aMessage copyFrom: 3 to: 10 ].
	(aMessage isNotEmpty and: [ aMessage first = 0 ]) ifFalse: [
		^ self failWith: 'the message begins neither with C3 01 nor with 00' ].
	aMessage size < 5 ifTrue: [ ^ self failWith: 'the message ends in its header' ].
	^ (aMessage copyFrom: 2 to: 5) asInteger
]

{ #category : 'private' }
AvroSchemaStore >> readerOf: aWriterSchema for: aReaderSchema [
	"To compare two schemas takes longer than to read a message, so I do it once. The others do not wait for it."

	| known |
	known := mutex critical: [ readers at: aReaderSchema ifAbsentPut: [ IdentityDictionary new ] ].
	^ (mutex critical: [ known at: aWriterSchema ifAbsent: [ nil ] ]) ifNil: [
			  | reader |
			  reader := aReaderSchema readerOf: aWriterSchema.
			  mutex critical: [ known at: aWriterSchema put: reader ] ]
]

{ #category : 'accessing' }
AvroSchemaStore >> schemaAt: aKey [
	"Answer the schema with a fingerprint, as eight bytes, or with a number."

	^ (mutex critical: [ schemas at: aKey ifAbsent: [ nil ] ]) ifNil: [
			  (absentBlock value: aKey)
				  ifNil: [
						  AvroUnknownSchemaError new
							  key: aKey;
							  signal: (self textForUnknown: aKey) ]
				  ifNotNil: [ :schema | self at: aKey put: schema ] ]
]

{ #category : 'accessing' }
AvroSchemaStore >> schemaOf: aMessage [
	"Answer the schema that a message was written with."

	^ self schemaAt: (self keyOf: aMessage)
]

{ #category : 'private' }
AvroSchemaStore >> textForUnknown: aKey [

	^ aKey isInteger
		  ifTrue: [ 'there is no schema with the number {1}' format: { aKey } ]
		  ifFalse: [ 'there is no schema with the fingerprint {1}' format: { aKey hex } ]
]
