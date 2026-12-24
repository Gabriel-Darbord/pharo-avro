"
I test that objects of ordinary classes are written and read, with AvroMapper and its mappings.
"
Class {
	#name : 'AvroMapperTest',
	#superclass : 'TestCase',
	#instVars : [
		'schema',
		'mapper',
		'ada'
	],
	#category : 'Avro-Tests-Objects',
	#package : 'Avro-Tests',
	#tag : 'Objects'
}

{ #category : 'helpers' }
AvroMapperTest >> mapAll [

	mapper mapClass: AvroSamplePerson to: 'org.example.Person'.
	(mapper mapClass: Point to: 'Address') createWith: [ :record | (record at: 'x') @ (record at: 'y') ]
]

{ #category : 'running' }
AvroMapperTest >> setUp [

	super setUp.
	schema := AvroSchema fromString: '{"type":"record","name":"Person","namespace":"org.example","fields":[
{"name":"full_name","type":"string"},
{"name":"age","type":["null","int"]},
{"name":"address","type":["null",{"type":"record","name":"Address","fields":[{"name":"x","type":"int"},{"name":"y","type":"int"}]}]}]}'.
	mapper := AvroMapper on: schema.
	ada := AvroSamplePerson new
		       fullName: 'Ada';
		       turn: 36;
		       address: 3 @ 4;
		       yourself
]

{ #category : 'tests' }
AvroMapperTest >> testDataOfAnotherSchema [

	| old person |
	self mapAll.
	old := AvroSchema fromString:
		       '{"type":"record","name":"Person","fields":[{"name":"address","type":{"type":"record","name":"Address","fields":[{"name":"x","type":"int"},{"name":"y","type":"int"}]}},{"name":"age","type":"int"},{"name":"full_name","type":"string"}]}'.
	person := mapper
		          decode: (old encode: {
					           ('full_name' -> 'Ada').
					           ('age' -> 36).
					           ('address' -> {
						            ('x' -> 3).
						            ('y' -> 4) } asDictionary) } asDictionary)
		          writtenWith: old.
	self assert: person address equals: 3 @ 4.
	self assert: (person hasAge: 36)
]

{ #category : 'tests' }
AvroMapperTest >> testDescribedWithBlocks [

	| person |
	(mapper mapClass: AvroSamplePerson to: 'Person')
		at: 'full_name' get: [ :each | each fullName asUppercase ] set: [ :each :value | each fullName: value , '!' ];
		at: 'age' get: [ :each | nil ] set: #turn:;
		at: 'address' get: [ :each | nil ] set: #address:.
	person := mapper decode: (mapper encode: ada).
	self assert: person fullName equals: 'ADA!'.
	self assert: (person hasAge: nil)
]

{ #category : 'tests' }
AvroMapperTest >> testDictionaryCanStillBeWritten [

	| bytes |
	self mapAll.
	bytes := mapper encode: {
			         ('full_name' -> 'Ada').
			         ('age' -> nil).
			         ('address' -> nil) } asDictionary.
	self assert: (mapper decode: bytes) fullName equals: 'Ada'
]

{ #category : 'tests' }
AvroMapperTest >> testFieldIsNotAMessageOfAllObjects [

	| record |
	record := AvroSchema fromString: '{"type":"record","name":"R","fields":[{"name":"class","type":"string"}]}'.
	mapper := AvroMapper on: record.
	mapper mapClass: AvroSamplePerson to: 'R'.
	self should: [ mapper encode: ada ] raise: AvroMappingError
]

{ #category : 'tests' }
AvroMapperTest >> testFile [

	| file people |
	self mapAll.
	file := FileSystem memory / 'people.avro'.
	file avroWrite: schema do: [ :writer |
			writer mapper: mapper.
			writer nextPut: ada ].
	file avroAppendDo: [ :writer |
			writer mapper: mapper.
			writer nextPut: ada ].
	people := file avroReadDo: [ :reader |
			          reader mapper: mapper.
			          reader upToEnd ].
	self assert: (people collect: [ :each | each address ]) asArray equals: {
			(3 @ 4).
			(3 @ 4) }
]

{ #category : 'tests' }
AvroMapperTest >> testFileWithAnotherSchemaIsRefused [

	| file |
	file := FileSystem memory / 'names.avro'.
	self should: [ file avroWrite: (AvroSchema fromString: '"string"') do: [ :writer | writer mapper: mapper ] ] raise: AvroFileError
]

{ #category : 'tests' }
AvroMapperTest >> testMadeClassHasAnAccessorForEachField [

	| class object |
	schema := AvroSchema fromString:
		          '{"type":"record","name":"Pair","fields":[{"name":"X","type":"int"},{"name":"_x","type":"int"}]}'.
	mapper := AvroMapper on: schema.
	class := (mapper makeClassesIn: 'Avro-Tests-Generated' prefix: 'AvroGenerated') first.
	[
		object := mapper decode: #[ 2 4 ].
		self assert: object x equals: 1.
		self assert: object field_x equals: 2.
		self assert: (mapper encode: object) equals: #[ 2 4 ] ] ensure: [
			class removeFromSystem.
			self packageOrganizer removePackage: 'Avro-Tests-Generated' ]
]

{ #category : 'tests' }
AvroMapperTest >> testMakeClasses [

	| classes person copy |
	schema := AvroSchema fromString:
		          '{"type":"record","name":"Person","doc":"Somebody.","fields":[{"name":"class","type":"string"},{"name":"value","type":"int"},{"name":"friend","type":["null","Person"]}]}'.
	mapper := AvroMapper on: schema.
	classes := mapper makeClassesIn: 'Avro-Tests-Generated' prefix: 'AvroGenerated'.
	[
		self assert: (classes collect: [ :each | each name ]) equals: #( AvroGeneratedPerson ).
		self assert: classes first comment equals: 'Somebody.'.
		person := classes first new
			          classValue: 'first';
			          value: 7;
			          friend: (classes first new
					           classValue: 'second';
					           value: 8;
					           yourself);
			          yourself.
		copy := mapper decode: (mapper encode: person).
		self assert: copy friend classValue equals: 'second'.
		self assert: copy value equals: 7.
		self should: [ (AvroMapper on: schema) makeClassesIn: 'Avro-Tests-Generated' prefix: 'AvroGenerated' ] raise: AvroMappingError ]
		ensure: [
				classes do: [ :each | each removeFromSystem ].
				self packageOrganizer removePackage: 'Avro-Tests-Generated' ]
]

{ #category : 'tests' }
AvroMapperTest >> testMissingAccessorIsNamed [

	mapper mapClass: Point to: 'Person'.
	self
		should: [ mapper encode: 3 @ 4 ]
		raise: AvroMappingError
		whoseDescriptionIncludes: 'full_name'
		description: 'the error does not name the field'
]

{ #category : 'tests' }
AvroMapperTest >> testObjectWithoutMappingIsRefused [

	self
		should: [ mapper encode: ada ]
		raise: AvroEncodeError
		whoseDescriptionIncludes: 'mapping'
		description: 'the error does not say what is missing'
]

{ #category : 'tests' }
AvroMapperTest >> testObjectsWithoutDescription [

	| bytes person |
	self mapAll.
	bytes := mapper encode: ada.
	self assert: bytes equals: (schema encode: {
				 ('full_name' -> 'Ada').
				 ('age' -> 36).
				 ('address' -> {
					  ('x' -> 3).
					  ('y' -> 4) } asDictionary) } asDictionary).
	person := mapper decode: bytes.
	self assert: person class equals: AvroSamplePerson.
	self assert: person fullName equals: 'Ada'.
	self assert: (person hasAge: 36).
	self assert: person address equals: 3 @ 4
]

{ #category : 'tests' }
AvroMapperTest >> testRecordsWithoutMappingStayRecords [

	| person |
	mapper mapClass: AvroSamplePerson to: 'Person'.
	ada address: {
			('x' -> 3).
			('y' -> 4) } asDictionary.
	person := mapper decode: (mapper encode: ada).
	self assert: (person address at: 'y') equals: 4
]

{ #category : 'tests' }
AvroMapperTest >> testTwoFieldsDoNotShareAnAccessor [
	"In camel case, both fields have the name of one message. The second value would replace the first one."

	schema := AvroSchema fromString:
		          '{"type":"record","name":"A","fields":[{"name":"key","type":"int"},{"name":"Key","type":"int"}]}'.
	mapper := AvroMapper on: schema.
	mapper mapClass: Association to: 'A'.
	self
		should: [ mapper decode: #[ 2 4 ] ]
		raise: AvroMappingError
		whoseDescriptionIncludes: 'the field Key'
		description: 'the error does not name the field'.
	self should: [ mapper encode: 1 -> 2 ] raise: AvroMappingError.
	schema := AvroSchema fromString:
		          '{"type":"record","name":"A","fields":[{"name":"full_name","type":"string"},{"name":"_full_name","type":"string"}]}'.
	mapper := AvroMapper on: schema.
	(mapper mapClass: AvroSamplePerson to: 'A') at: '_full_name' get: #fullName set: #fullName:.
	self
		should: [ mapper encode: ada ]
		raise: AvroMappingError
		whoseDescriptionIncludes: '#fullName for two fields'
		description: 'the error does not name the message'
]

{ #category : 'tests' }
AvroMapperTest >> testUnionOfClasses [

	| union value |
	union := AvroSchema fromString:
		         '[{"type":"record","name":"A","fields":[{"name":"x","type":"int"}]},{"type":"record","name":"B","fields":[{"name":"key","type":"int"}]}]'.
	mapper := AvroMapper on: union.
	(mapper mapClass: Point to: 'A') at: 'x' get: #x set: #setX:.
	(mapper mapClass: Association to: 'B') at: 'key' get: #key set: #key:.
	value := mapper decode: (mapper encode: 7 -> 8).
	self assert: value class equals: Association.
	self assert: value key equals: 7
]

{ #category : 'tests' }
AvroMapperTest >> testWrongNamesAreRefused [

	self should: [ mapper mapClass: Point ] raise: AvroMappingError.
	self should: [ (mapper mapClass: Point to: 'Address') at: 'z' get: #x set: #setX: ] raise: AvroMappingError
]
