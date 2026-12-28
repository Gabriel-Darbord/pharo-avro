"
I give each test a registry inside the image, the fake, and a client for it.
"
Class {
	#name : 'AvroRegistryTestCase',
	#superclass : 'TestCase',
	#instVars : [
		'fake',
		'registry'
	],
	#category : 'Avro-Registry-Tests-Registry',
	#package : 'Avro-Registry-Tests',
	#tag : 'Registry'
}

{ #category : 'testing' }
AvroRegistryTestCase class >> isAbstract [

	^ self == AvroRegistryTestCase
]

{ #category : 'helpers' }
AvroRegistryTestCase >> addressSchema [

	^ AvroSchema fromString:
		  '{"type":"record","name":"Address","namespace":"shop","fields":[{"name":"city","type":"string"},{"name":"kind","type":{"type":"enum","name":"Kind","symbols":["HOME","WORK"]}}]}'
]

{ #category : 'helpers' }
AvroRegistryTestCase >> answerOnce: aJsonValue [
	"The next request gets this answer, and the ones after it the right one."

	| isFirst |
	isFirst := true.
	fake handler: [ :request |
			isFirst ifTrue: [
					isFirst := false.
					fake json: aJsonValue ] ]
]

{ #category : 'helpers' }
AvroRegistryTestCase >> error: anErrorClass from: aBlock [
	"Answer the error, to look at it."

	aBlock
		on: anErrorClass
		do: [ :error | ^ error ].
	^ self fail: anErrorClass name , ' was not signalled'
]

{ #category : 'helpers' }
AvroRegistryTestCase >> newRegistry [

	^ (AvroSchemaRegistry on: fake url)
		  timeout: 5 seconds;
		  yourself
]

{ #category : 'helpers' }
AvroRegistryTestCase >> person [

	^ {
		  ('name' -> 'Ada').
		  ('home' -> {
			   ('city' -> 'London').
			   ('kind' -> 'HOME') } asDictionary).
		  ('other' -> nil).
		  ('best' -> 'WORK') } asDictionary
]

{ #category : 'helpers' }
AvroRegistryTestCase >> personSchema [
	"It uses the types of the address, and has them in it."

	| parser |
	parser := AvroSchemaParser new.
	parser parseString: self addressSchema jsonString.
	^ parser parseString:
		  '{"type":"record","name":"Person","namespace":"shop","fields":[{"name":"name","type":"string"},{"name":"home","type":"Address"},{"name":"other","type":["null","Address"],"default":null},{"name":"best","type":"Kind"}]}'
]

{ #category : 'helpers' }
AvroRegistryTestCase >> placeWith: aPointText [
	"A schema that has the point in it."

	^ AvroSchema fromString: ('{"type":"record","name":"Place","fields":[{"name":"at","type":<1s>}]}' expandMacrosWith: aPointText)
]

{ #category : 'helpers' }
AvroRegistryTestCase >> point: aName and: anotherName [
	"The order of the fields is the order of their bytes."

	^ '{"type":"record","name":"Point","fields":[{"name":"<1s>","type":"int"},{"name":"<2s>","type":"int"}]}'
		  expandMacrosWith: aName
		  with: anotherName
]

{ #category : 'running' }
AvroRegistryTestCase >> setUp [

	super setUp.
	fake := AvroFakeRegistry new.
	fake start.
	registry := self newRegistry
]

{ #category : 'running' }
AvroRegistryTestCase >> tearDown [

	fake ifNotNil: [ fake stop ].
	super tearDown
]
