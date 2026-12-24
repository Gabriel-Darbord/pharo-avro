"
I am a field of a record: a name, a type, and what a reader does when the data does not have me.

My default is the JSON value that the schema gives. defaultValue answers it as a value of my type.

```
| schema |
schema := AvroSchema fromString: '{""type"":""record"",""name"":""Point"",""fields"":[
	{""name"":""x"",""type"":""double"",""default"":1}]}'.
(schema fieldNamed: 'x') defaultValue
```
"
Class {
	#name : 'AvroField',
	#superclass : 'Object',
	#instVars : [
		'name',
		'aliases',
		'doc',
		'order',
		'type',
		'default',
		'hasDefault',
		'defaultBytes',
		'attributes'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroField >> aliases [
	"The other names that data may have been written with."

	^ aliases
]

{ #category : 'accessing' }
AvroField >> aliases: anArray [

	aliases := anArray
]

{ #category : 'accessing' }
AvroField >> attributes [
	"The attributes in my JSON text that the specification does not define."

	^ attributes ifNil: [ OrderedDictionary new ]
]

{ #category : 'accessing' }
AvroField >> attributes: aDictionary [

	attributes := aDictionary ifNotEmpty: [ aDictionary ] ifEmpty: [ nil ]
]

{ #category : 'accessing' }
AvroField >> default [
	"The JSON value of my default. It is also nil when I have none: ask hasDefault."

	^ default
]

{ #category : 'accessing' }
AvroField >> default: aJsonValue [

	default := aJsonValue.
	hasDefault := true
]

{ #category : 'accessing' }
AvroField >> defaultBytes [
	"Answer my default as the bytes that a writer would have written for it."

	^ defaultBytes ifNil: [
			  hasDefault ifFalse: [ ^ AvroError signal: ('the field "{1}" has no default' format: { name }) ].
			  self encodeDefaultWith: AvroDefaultEncoder new ]
]

{ #category : 'accessing' }
AvroField >> defaultValue [
	"Answer my default as a value of my type, a new one each time."

	^ type decode: self defaultBytes
]

{ #category : 'accessing' }
AvroField >> doc [

	^ doc
]

{ #category : 'accessing' }
AvroField >> doc: aString [

	doc := aString
]

{ #category : 'private' }
AvroField >> encodeDefaultWith: aDefaultEncoder [

	aDefaultEncoder
		reset;
		encodeJson: default as: type.
	^ defaultBytes := aDefaultEncoder contents
]

{ #category : 'testing' }
AvroField >> hasDefault [

	^ hasDefault
]

{ #category : 'initialization' }
AvroField >> initialize [

	super initialize.
	aliases := #(  ).
	order := 'ascending'.
	hasDefault := false
]

{ #category : 'accessing' }
AvroField >> name [

	^ name
]

{ #category : 'accessing' }
AvroField >> name: aString [

	name := aString
]

{ #category : 'accessing' }
AvroField >> order [
	"How records are sorted by me: 'ascending', 'descending' or 'ignore'. I keep it, and nothing here sorts."

	^ order
]

{ #category : 'accessing' }
AvroField >> order: aString [

	order := aString
]

{ #category : 'printing' }
AvroField >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name;
		nextPut: $)
]

{ #category : 'accessing' }
AvroField >> type [

	^ type
]

{ #category : 'accessing' }
AvroField >> type: aSchema [

	type := aSchema
]
