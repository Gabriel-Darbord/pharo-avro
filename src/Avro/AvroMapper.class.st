"
I read and write objects of your own classes in place of AvroRecords. I have a schema, and for each class an AvroMapping that says which record of the schema it is.

A mapping is derived from the schema: the value of the field x is read with the message x and written with x:, or directly in the variable x. The field first_name can also be firstName in the class. Where the names differ, say it with at:get:set:.

```
| schema mapper bytes |
schema := AvroSchema fromString: '{""type"":""record"",""name"":""Pair"",""fields"":[{""name"":""left"",""type"":""int""},{""name"":""right"",""type"":""string""}]}'.
mapper := AvroMapper on: schema.
(mapper mapClass: Association to: 'Pair')
	at: 'left' get: #key set: #key:;
	at: 'right' get: #value set: #value:.
bytes := mapper encode: 1 -> 'one'.
mapper decode: bytes
```

Records of the schema without a mapping stay AvroRecords. A record of a class with a mapping can still be written from a Dictionary or an AvroRecord.

For files, give me to an AvroFileReader or an AvroFileWriter with the message mapper:.
"
Class {
	#name : 'AvroMapper',
	#superclass : 'Object',
	#instVars : [
		'schema',
		'mappings'
	],
	#category : 'Avro-Objects',
	#package : 'Avro',
	#tag : 'Objects'
}

{ #category : 'instance creation' }
AvroMapper class >> on: aSchema [

	^ self new
		  setSchema: aSchema;
		  yourself
]

{ #category : 'reading' }
AvroMapper >> decode: aByteArray [
	"Answer the object whose bytes are given, all of them."

	^ self decode: aByteArray with: schema
]

{ #category : 'private' }
AvroMapper >> decode: aByteArray with: aSchema [

	| decoder value |
	decoder := self decoder
		           on: aByteArray;
		           yourself.
	value := decoder decode: aSchema.
	decoder checkAtEnd.
	^ value
]

{ #category : 'reading' }
AvroMapper >> decode: aByteArray writtenWith: aSchema [
	"Answer the object whose bytes were written with another schema."

	^ self decode: aByteArray with: (schema readerOf: aSchema)
]

{ #category : 'reading' }
AvroMapper >> decoder [
	"Answer a new decoder that makes objects of my classes."

	^ AvroDecoder new
		  mapper: self;
		  yourself
]

{ #category : 'writing' }
AvroMapper >> encode: anObject [

	^ self encoder
		  encode: anObject as: schema;
		  contents
]

{ #category : 'writing' }
AvroMapper >> encodeFramed: anObject id: anInteger [
	"Answer the object with the header that schema registries want."

	^ schema frame: (self encode: anObject) id: anInteger
]

{ #category : 'writing' }
AvroMapper >> encodeMessage: anObject [
	"Answer the object as a single object of the specification: with the fingerprint of the schema."

	^ schema messageWith: (self encode: anObject)
]

{ #category : 'writing' }
AvroMapper >> encoder [
	"Answer a new encoder that takes objects of my classes."

	^ AvroEncoder new
		  mapper: self;
		  yourself
]

{ #category : 'initialization' }
AvroMapper >> initialize [

	super initialize.
	mappings := IdentityDictionary new
]

{ #category : 'mapping' }
AvroMapper >> makeClassesIn: aPackageName prefix: aString [
	"Make a class for each record that has no mapping, and map it. Answer the new classes. The prefix comes before the name of the record."

	^ (AvroClassMaker new
		   setMapper: self packageName: aPackageName prefix: aString;
		   yourself) makeClasses
]

{ #category : 'mapping' }
AvroMapper >> mapClass: aClass [
	"Map a class to the record with its name."

	^ self mapClass: aClass to: aClass name asString
]

{ #category : 'mapping' }
AvroMapper >> mapClass: aClass to: aString [
	"Map a class to the record with this name. The namespace can be left out when only one record has the name. Answer the mapping, which can be told more."

	^ self mapClass: aClass toRecord: (self recordNamed: aString)
]

{ #category : 'mapping' }
AvroMapper >> mapClass: aClass toRecord: aRecordSchema [

	^ mappings at: aRecordSchema put: (AvroMapping new
			   setClass: aClass schema: aRecordSchema;
			   yourself)
]

{ #category : 'accessing' }
AvroMapper >> mappingOf: aRecordSchema [
	"Answer the mapping of a record, or nil."

	^ mappings at: aRecordSchema ifAbsent: [ nil ]
]

{ #category : 'private' }
AvroMapper >> recordNamed: aString [

	| found |
	found := self records select: [ :each | each fullName = aString ].
	found ifEmpty: [ found := self records select: [ :each | each name = aString ] ].
	found size = 1 ifTrue: [ ^ found first ].
	^ AvroMappingError signal: (found ifEmpty: [ 'the schema has no record named ' , aString ] ifNotEmpty: [
				   'the schema has more than one record named {1}: {2}' format: {
						   aString.
						   (', ' join: (found collect: [ :each | each fullName ])) } ])
]

{ #category : 'accessing' }
AvroMapper >> records [
	"Answer the records of the schema, each one once."

	| records |
	records := OrderedCollection new.
	schema allSchemasDo: [ :each | each isRecord ifTrue: [ records add: each ] ].
	^ records asArray
]

{ #category : 'accessing' }
AvroMapper >> schema [

	^ schema
]

{ #category : 'initialization' }
AvroMapper >> setSchema: aSchema [

	schema := aSchema
]
