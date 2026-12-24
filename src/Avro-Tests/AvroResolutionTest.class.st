"
I test that data is read with another schema than the one it was written with, and that all reasons are named when it cannot be.
"
Class {
	#name : 'AvroResolutionTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Resolution',
	#package : 'Avro-Tests',
	#tag : 'Resolution'
}

{ #category : 'helpers' }
AvroResolutionTest >> read: aValue from: aWriterText with: aReaderText [
	"Write the value with the first schema, and read it with the second one."

	| writer |
	writer := AvroSchema fromString: aWriterText.
	^ (AvroSchema fromString: aReaderText) decode: (writer encode: aValue) writtenWith: writer
]

{ #category : 'helpers' }
AvroResolutionTest >> reasonsWhy: aReaderText cannotRead: aWriterText [

	| reader writer |
	reader := AvroSchema fromString: aReaderText.
	writer := AvroSchema fromString: aWriterText.
	^ (reader incompatibilitiesWith: writer) collect: [ :each | each kind -> each place ]
]

{ #category : 'helpers' }
AvroResolutionTest >> record: aString [
	"Answer the text of a record with these fields."

	^ '{"type":"record","name":"R","fields":[' , aString , ']}'
]

{ #category : 'tests - records' }
AvroResolutionTest >> testAliases [

	| old new |
	old := '{"type":"record","name":"old.Person","fields":[{"name":"nom","type":"string"},{"name":"b","type":"int"}]}'.
	new := '{"type":"record","name":"new.User","aliases":["old.Person"],"fields":[{"name":"a","aliases":["b"],"type":"int"},{"name":"name","aliases":["label","nom"],"type":"string"}]}'.
	self
		assert: (self
				 read: {
						 ('nom' -> 'Ada').
						 ('b' -> 7) } asDictionary
				 from: old
				 with: new) values
		equals: #( 7 'Ada' )
]

{ #category : 'tests' }
AvroResolutionTest >> testAllReasons [

	| old new |
	old := self record:
		       '{"name":"a","type":"string"},{"name":"b","type":{"type":"array","items":{"type":"map","values":"string"}}},{"name":"c","type":{"type":"record","name":"S","fields":[{"name":"d","type":["null","int"]}]}}'.
	new := self record:
		       '{"name":"a","type":"int"},{"name":"n","type":"int"},{"name":"b","type":{"type":"array","items":{"type":"map","values":"int"}}},{"name":"c","type":{"type":"record","name":"S","fields":[{"name":"d","type":"int"},{"name":"e","type":"int"}]}}'.
	self assert: (self reasonsWhy: new cannotRead: old) equals: {
			(#type -> 'a').
			(#missingDefault -> 'n').
			(#type -> 'b[]{}').
			(#type -> 'c.d').
			(#missingDefault -> 'c.e') }
]

{ #category : 'tests - types' }
AvroResolutionTest >> testArraysAndMaps [

	self
		assert: (self read: #( 1 2 ) from: '{"type":"array","items":"int"}' with: '{"type":"array","items":"double"}')
		equals: #( 1.0 2.0 ).
	self
		assert: (self read: { ('a' -> 1) } asDictionary from: '{"type":"map","values":"int"}' with: '{"type":"map","values":"double"}')
		equals: { ('a' -> 1.0) } asDictionary.
	self
		should: [ self read: #(  ) from: '{"type":"array","items":"int"}' with: '{"type":"array","items":"string"}' ]
		raise: AvroResolutionError
]

{ #category : 'tests - records' }
AvroResolutionTest >> testDefaultsAreNotShared [
	"A change of the default in one record does not change the next one."

	| writer reader decoder first |
	writer := AvroSchema fromString: (self record: '{"name":"a","type":"int"}').
	reader := (AvroSchema fromString: (self record: '{"name":"list","type":{"type":"array","items":"int"},"default":[1,2]}'))
		          readerOf: writer.
	decoder := AvroDecoder on: #[ 2 2 ].
	first := decoder decode: reader.
	(first at: 'list') at: 1 put: 99.
	self assert: ((decoder decode: reader) at: 'list') equals: #( 1 2 )
]

{ #category : 'tests - errors' }
AvroResolutionTest >> testEmptyCollectionNeedsNoValueOfItems [
	"The types of the items match, because one of them is a union. That no value can be read matters only for an item."

	#( '{"type":"array","items":{1}}' '{"type":"map","values":{1}}' ) do: [ :each |
			| writer reader |
			writer := AvroSchema fromString: (each copyReplaceAll: '{1}' with: '"string"').
			reader := AvroSchema fromString: (each copyReplaceAll: '{1}' with: '["null","int"]').
			self deny: (reader canRead: writer).
			self assertEmpty: (reader decode: #[ 0 ] writtenWith: writer).
			self should: [ reader decode: #[ 2 0 0 0 ] writtenWith: writer ] raise: AvroResolutionError ]
]

{ #category : 'tests - types' }
AvroResolutionTest >> testEnum [

	| old |
	old := '{"type":"enum","name":"E","symbols":["A","B","C"]}'.
	self assert: (self read: #C from: old with: '{"type":"enum","name":"E","symbols":["C","A"]}') equals: #C.
	self assert: (self read: #B from: old with: '{"type":"enum","name":"E","symbols":["C","A"],"default":"A"}') equals: #A.
	self should: [ self read: #B from: old with: '{"type":"enum","name":"E","symbols":["C","A"]}' ] raise: AvroResolutionError.
	self assert: (self reasonsWhy: '{"type":"enum","name":"E","symbols":["C","A"]}' cannotRead: old) equals: { (#enumSymbols -> '') }.
	self assert: (self reasonsWhy: '{"type":"enum","name":"E","symbols":["C","A"],"default":"A"}' cannotRead: old) equals: #(  )
]

{ #category : 'tests - records' }
AvroResolutionTest >> testFieldsInAnotherOrder [

	| record |
	record := self
		          read: {
				          ('a' -> 1).
				          ('b' -> 'two').
				          ('c' -> true) } asDictionary
		          from: (self record: '{"name":"a","type":"int"},{"name":"b","type":"string"},{"name":"c","type":"boolean"}')
		          with: (self record: '{"name":"c","type":"boolean"},{"name":"a","type":"long"}').
	self assert: record keys equals: #( 'c' 'a' ).
	self assert: record values equals: #( true 1 )
]

{ #category : 'tests' }
AvroResolutionTest >> testFile [
	"A file has the schema of its writer, and the reader brings its own."

	(AvroRepository fileAt: #( 'avro-1.12.2' 'weather.avro' )) avroReadDo: [ :reader |
			reader readerSchema: (AvroSchema fromString:
					 '{"type":"record","name":"Weather","fields":[{"name":"temp","type":"double"},{"name":"place","type":"string","aliases":["station"]},{"name":"wind","type":["null","int"],"default":null}]}').
			self assert: reader next values equals: #( 0.0 '011990-99999' nil ).
			self assert: reader upToEnd size equals: 4.
			self should: [ reader readerSchema: (AvroSchema fromString: '"int"') ] raise: AvroResolutionError ]
]

{ #category : 'tests - types' }
AvroResolutionTest >> testFixed [

	| old |
	old := '{"type":"fixed","name":"old.F","size":2}'.
	self assert: (self read: #[ 1 2 ] from: old with: '{"type":"fixed","name":"new.F","size":2}') equals: #[ 1 2 ].
	self assert: (self read: #[ 1 2 ] from: old with: '{"type":"fixed","name":"G","aliases":["old.F"],"size":2}') equals: #[ 1 2 ].
	self assert: (self reasonsWhy: '{"type":"fixed","name":"F","size":3}' cannotRead: old) equals: { (#fixedSize -> '') }.
	self assert: (self reasonsWhy: '{"type":"fixed","name":"G","size":2}' cannotRead: old) equals: { (#name -> '') }
]

{ #category : 'tests - unions' }
AvroResolutionTest >> testKeepsBranches [

	| writer reader decoder |
	writer := AvroSchema fromString: '"int"'.
	reader := AvroSchema fromString: '["null","long"]'.
	decoder := AvroDecoder on: #[ 10 ].
	decoder keepsBranches: true.
	self assert: (decoder decode: (reader readerOf: writer)) equals: (AvroBranch named: 'long' value: 5)
]

{ #category : 'tests' }
AvroResolutionTest >> testLargeNegativeLongAsDouble [
	"Pharo itself rounds these two to the Float next to the nearest one."

	#( -6716725894592870917 -5819316668730980868 ) do: [ :each |
			| nearest double |
			nearest := each negated asFloat negated.
			double := AvroSchema fromString: '"double"'.
			self assert: (self read: each from: '"long"' with: '"double"') equals: nearest.
			self assert: (self read: each from: '"long"' with: '"float"') equals: nearest.
			self assert: (double decode: (double encode: each)) equals: nearest.
			self assert: (double decodeJson: each printString) equals: nearest ]
]

{ #category : 'tests - types' }
AvroResolutionTest >> testLargerNumbers [

	#( #( 'int' 'long' ) #( 'int' 'float' ) #( 'int' 'double' ) #( 'long' 'float' ) #( 'long' 'double' ) #( 'float' 'double' ) ) do: [
			:pair |
			| value |
			value := self read: 7 from: (AvroJsonWriter print: pair first) with: (AvroJsonWriter print: pair second).
			self assert: value equals: 7.
			self assert: value isFloat equals: pair second ~= 'long' ]
]

{ #category : 'tests - records' }
AvroResolutionTest >> testNameBeforeAlias [
	"Only a lenient parser takes a field with the alias b beside a field b. The field b is found by its name, and the alias finds nothing."

	| writer reader |
	writer := AvroSchema fromString: (self record: '{"name":"b","type":"int"}').
	reader := AvroSchemaParser new
		          beLenient;
		          parseString: (self record: '{"name":"a","aliases":["b"],"type":"int","default":0},{"name":"b","type":"int"}').
	self assert: (reader decode: #[ 14 ] writtenWith: writer) values equals: #( 0 7 )
]

{ #category : 'tests - records' }
AvroResolutionTest >> testNewFieldWithDefault [

	| old new |
	old := self record: '{"name":"a","type":"int"}'.
	new := self record:
		       '{"name":"n","type":["null","int"],"default":null},{"name":"a","type":"int"},{"name":"list","type":{"type":"array","items":"int"},"default":[1,2]},{"name":"s","type":"string","default":"x"},{"name":"i","type":"int","default":5}'.
	self assert: (self read: { ('a' -> 1) } asDictionary from: old with: new) values equals: #( nil 1 #( 1 2 ) 'x' 5 )
]

{ #category : 'tests - records' }
AvroResolutionTest >> testNewFieldWithoutDefault [

	| old new |
	old := self record: '{"name":"a","type":"int"}'.
	new := self record: '{"name":"b","type":"int"},{"name":"a","type":"int"}'.
	self
		should: [ self read: { ('a' -> 1) } asDictionary from: old with: new ]
		raise: AvroResolutionError
		withExceptionDo: [ :error | self assert: (error messageText includesSubstring: 'b: the writer has no such field in R') ]
]

{ #category : 'tests' }
AvroResolutionTest >> testOnlyReads [

	| reader |
	reader := (AvroSchema fromString: '"double"') readerOf: (AvroSchema fromString: '"int"').
	self should: [ reader encode: 1 ] raise: AvroError.
	self assert: reader printString equals: 'an AvroPromotedSchema(double)'
]

{ #category : 'tests - types' }
AvroResolutionTest >> testPromotedValuesFitTheWriter [
	"The type of the reader has more values than the one of the writer. The bytes still have to be a value of the writer."

	#( #( '"int"' '"long"' #[ 128 128 128 128 16 ] ) #( '"int"' '"long"' #[ 128 128 128 128 128 0 ] )
	   #( '"int"' '"double"' #[ 128 128 128 128 16 ] ) #( '"string"' '"bytes"' #[ 2 255 ] ) ) do: [ :each |
			self
				should: [ (AvroSchema fromString: each second) decode: each third writtenWith: (AvroSchema fromString: each first) ]
				raise: AvroDecodeError ].
	self assert: (self read: -16r80000000 from: '"int"' with: '"long"') equals: -16r80000000.
	self assert: (self read: (String with: (Character value: 233)) from: '"string"' with: '"bytes"') equals: #[ 195 169 ].
	self assert: (self read: 1000 from: '"int"' with: '{"type":"long","logicalType":"timestamp-millis"}') equals: (DateAndTime
			 year: 1970
			 month: 1
			 day: 1
			 hour: 0
			 minute: 0
			 second: 1
			 offset: 0 hours)
]

{ #category : 'tests - records' }
AvroResolutionTest >> testRecordThatContainsItself [

	| old new value |
	old := '{"type":"record","name":"Node","fields":[{"name":"value","type":"int"},{"name":"next","type":["null","Node"]}]}'.
	new := '{"type":"record","name":"Node","fields":[{"name":"next","type":["null","Node"]},{"name":"value","type":"double"},{"name":"tag","type":"string","default":"new"}]}'.
	value := self
		         read: {
				         ('value' -> 1).
				         ('next' -> {
					          ('value' -> 2).
					          ('next' -> nil) } asDictionary) } asDictionary
		         from: old
		         with: new.
	self assert: (value at: 'value') equals: 1.0.
	self assert: (value at: 'next') values equals: #( nil 2.0 'new' )
]

{ #category : 'tests' }
AvroResolutionTest >> testSameSchema [
	"With the same schema on both sides each value of a union keeps its type. When only a part of two schemas is the same, the first type that matches is taken."

	| schema |
	schema := AvroSchema fromString: (AvroRepository textAt: #( 'avro-1.12.2' 'interop.avsc' )).
	self assert: (schema readerOf: schema) identicalTo: schema.
	self assert: (schema canRead: schema).
	self assert: (self read: 5 from: '["double","int"]' with: '["double","int"]') equals: 5.
	self assert: (self read: 5 from: '["int","double"]' with: '["double","int"]') isFloat
]

{ #category : 'tests - types' }
AvroResolutionTest >> testSmallerNumbers [

	#( #( 'long' 'int' ) #( 'float' 'long' ) #( 'double' 'float' ) #( 'int' 'boolean' ) #( 'int' 'string' ) ) do: [ :pair |
		self should: [ self read: 1 from: (AvroJsonWriter print: pair first) with: (AvroJsonWriter print: pair second) ] raise: AvroResolutionError ]
]

{ #category : 'tests - types' }
AvroResolutionTest >> testStringsAndBytes [

	self assert: (self read: 'Ada' from: '"string"' with: '"bytes"') equals: 'Ada' asByteArray.
	self assert: (self read: 'Ada' asByteArray from: '"bytes"' with: '"string"') equals: 'Ada'.
	self should: [ self read: #[ 255 ] from: '"bytes"' with: '"string"' ] raise: AvroDecodeError
]

{ #category : 'tests - unions' }
AvroResolutionTest >> testUnionOfTheReader [
	"The first type that matches is taken, also when a later one is the same."

	self assert: (self read: 5 from: '"int"' with: '["null","int"]') equals: 5.
	self assert: (self read: 5 from: '"int"' with: '["string","double","int"]') isFloat.
	self assert: (self reasonsWhy: '["null","string"]' cannotRead: '"int"') equals: { (#unionBranch -> '') }
]

{ #category : 'tests - unions' }
AvroResolutionTest >> testUnionOfTheWriter [
	"Only the types that come in the data have to be readable."

	self assert: (self read: 5 from: '["null","int"]' with: '"int"') equals: 5.
	self should: [ self read: nil from: '["null","int"]' with: '"int"' ] raise: AvroResolutionError.
	self assert: (self reasonsWhy: '"int"' cannotRead: '["null","int"]') equals: { (#type -> '') }.
	self
		should: [ (AvroSchema fromString: '"int"') readerOf: (AvroSchema fromString: '["null","string"]') ]
		raise: AvroResolutionError
]

{ #category : 'tests - unions' }
AvroResolutionTest >> testUnionWithSameShortNames [
	"The specification compares names without their namespace, and takes the first type that matches. Data of the same schema is not compared at all, and each value keeps its type."

	| union reader writer value |
	union := '[{"type":"record","name":"a.R","fields":[{"name":"x","type":"int"}]},{"type":"record","name":"b.R","fields":[{"name":"y","type":"int"}]}]'.
	value := self read: { ('y' -> 1) } asDictionary from: union with: union.
	self assert: value schema fullName equals: 'b.R'.
	self assertEmpty: (self reasonsWhy: union cannotRead: union).
	writer := '{"type":"record","name":"b.R","fields":[{"name":"x","type":"int"}]}'.
	reader := '[{"type":"record","name":"a.R","fields":[{"name":"x","type":"int"}]},' , writer , ']'.
	value := self read: { ('x' -> 1) } asDictionary from: writer with: reader.
	self assert: value schema fullName equals: 'a.R'
]

{ #category : 'tests - unions' }
AvroResolutionTest >> testUnionsOfBoth [

	| old new |
	old := '["null","int","string"]'.
	new := '["string","long"]'.
	self assert: (self read: 5 from: old with: new) equals: 5.
	self assert: (self read: 'a' from: old with: new) equals: 'a'.
	self should: [ self read: nil from: old with: new ] raise: AvroResolutionError.
	self assert: (self reasonsWhy: new cannotRead: old) equals: { (#unionBranch -> '') }
]

{ #category : 'tests - records' }
AvroResolutionTest >> testWrongRecordThatContainsItself [
	"The error is found although the record is still being compared when it comes again."

	| old new |
	old := '{"type":"record","name":"Node","fields":[{"name":"next","type":["null","Node"]},{"name":"value","type":"int"}]}'.
	new := '{"type":"record","name":"Node","fields":[{"name":"next","type":["null","Node"]},{"name":"value","type":"string"}]}'.
	self assert: (self reasonsWhy: new cannotRead: old) equals: { (#type -> 'value') }.
	self
		should: [
				self
					read: {
							('value' -> 1).
							('next' -> nil) } asDictionary
					from: old
					with: new ]
		raise: AvroResolutionError
]
