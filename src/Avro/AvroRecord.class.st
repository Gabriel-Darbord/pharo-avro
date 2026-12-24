"
I am a value of a record: one value for each field of my schema. I understand the messages of a Dictionary that a reader needs.

```
| schema record |
schema := AvroSchema fromString: '{""type"":""record"",""name"":""Point"",""fields"":[
	{""name"":""x"",""type"":""int""},
	{""name"":""y"",""type"":""int""}]}'.
record := schema decode: #[ 2 4 ].
(record at: 'x') -> record asDictionary
```
"
Class {
	#name : 'AvroRecord',
	#superclass : 'Object',
	#instVars : [
		'schema',
		'values'
	],
	#category : 'Avro-Binary',
	#package : 'Avro',
	#tag : 'Binary'
}

{ #category : 'instance creation' }
AvroRecord class >> schema: aRecordSchema values: anArray [

	^ self new
		  setSchema: aRecordSchema values: anArray;
		  yourself
]

{ #category : 'comparing' }
AvroRecord >> = anObject [
	"Records are equal when their types have the same name and the same fields, with equal values."

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	(schema == anObject schema or: [
		 schema fullName = anObject schema fullName and: [ schema fieldNames = anObject schema fieldNames ] ]) ifFalse: [ ^ false ].
	^ values = anObject values
]

{ #category : 'converting' }
AvroRecord >> asDictionary [
	"Answer the names of my fields and their values, in their order. The records in my values stay as they are."

	| result |
	result := OrderedDictionary new: values size.
	self keysAndValuesDo: [ :name :value | result at: name put: value ].
	^ result
]

{ #category : 'accessing' }
AvroRecord >> at: aName [

	^ self at: aName ifAbsent: [ KeyNotFound signalFor: aName in: self ]
]

{ #category : 'accessing' }
AvroRecord >> at: aName ifAbsent: aBlock [

	| index |
	index := schema indexOfFieldNamed: aName.
	^ index = 0
		  ifTrue: [ aBlock value ]
		  ifFalse: [ values at: index ]
]

{ #category : 'accessing' }
AvroRecord >> at: aName put: anObject [
	"Set the value of a field. I have the fields of my schema and no others."

	| index |
	index := schema indexOfFieldNamed: aName.
	^ index = 0
		  ifTrue: [ KeyNotFound signalFor: aName in: self ]
		  ifFalse: [ values at: index put: anObject ]
]

{ #category : 'comparing' }
AvroRecord >> hash [

	^ schema fullName hash bitXor: values hash
]

{ #category : 'testing' }
AvroRecord >> includesKey: aName [

	^ (schema indexOfFieldNamed: aName) > 0
]

{ #category : 'accessing' }
AvroRecord >> keys [

	^ schema fieldNames
]

{ #category : 'enumerating' }
AvroRecord >> keysAndValuesDo: aBlock [

	schema fields with: values do: [ :field :value | aBlock value: field name value: value ]
]

{ #category : 'copying' }
AvroRecord >> postCopy [

	super postCopy.
	values := values copy
]

{ #category : 'printing' }
AvroRecord >> printOn: aStream [

	aStream
		nextPutAll: schema name;
		nextPut: $(.
	self asDictionary associations
		do: [ :each |
				aStream
					nextPutAll: each key;
					nextPut: $:;
					space;
					print: each value ]
		separatedBy: [ aStream space ].
	aStream nextPut: $)
]

{ #category : 'accessing' }
AvroRecord >> schema [

	^ schema
]

{ #category : 'initialization' }
AvroRecord >> setSchema: aRecordSchema values: anArray [

	schema := aRecordSchema.
	values := anArray
]

{ #category : 'accessing' }
AvroRecord >> values [
	"The values of my fields, in the order of the schema."

	^ values
]
