"
I test what the inspector shows of schemas and files, without opening a window.
"
Class {
	#name : 'AvroInspectorTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Inspector',
	#package : 'Avro-Tests',
	#tag : 'Inspector'
}

{ #category : 'helpers' }
AvroInspectorTest >> previewOf: aPath [

	^ AvroFilePreview on: (AvroRepository fileAt: aPath)
]

{ #category : 'tests - files' }
AvroInspectorTest >> testFile [

	| preview |
	preview := self previewOf: #( 'avro-1.12.2' 'weather.avro' ).
	self assert: preview problem isNil.
	self assert: preview summary equals: 'all 5 records, packed with null'.
	self assert: (preview columns collect: [ :each | each key ]) equals: #( 'station' 'time' 'temp' ).
	self assert: (preview columns first value value: preview records first) equals: '011990-99999'.
	self assertCollection: (preview metadataRows collect: [ :each | each key ]) hasSameElements: #( 'avro.codec' 'avro.schema' )
]

{ #category : 'tests - files' }
AvroInspectorTest >> testMissingCodec [
	"The schema and the metadata can be shown all the same."

	| preview |
	preview := self previewOf: #( 'avro-1.12.2' 'weather-snappy.avro' ).
	self assertEmpty: preview records.
	self assert: (preview problem includesSubstring: 'snappy').
	self assert: preview schema fieldNames size equals: 3
]

{ #category : 'tests - files' }
AvroInspectorTest >> testOnlyAvroFilesHavePanes [

	| other |
	self assert: (AvroRepository fileAt: #( 'avro-1.12.2' 'weather.avro' )) isAvroFile.
	self deny: (AvroRepository fileAt: #( 'avro-1.12.2' 'weather.json' )) isAvroFile.
	other := FileSystem memory / 'other.avro'.
	self deny: other isAvroFile.
	other binaryWriteStreamDo: [ :stream | stream nextPutAll: #[ 79 98 ] ].
	self deny: other isAvroFile
]

{ #category : 'tests - files' }
AvroInspectorTest >> testOnlyTheFirstRecords [

	| preview |
	preview := self previewOf: #( 'avro-1.12.2' 'syncInMeta.avro' ).
	self assert: preview records size equals: AvroFilePreview maximumCount.
	self assert: (preview summary beginsWith: 'the first 200 records')
]

{ #category : 'tests - panes' }
AvroInspectorTest >> testPanesCanBeMade [

	| builder file schema |
	builder := SpPresenter new.
	file := AvroRepository fileAt: #( 'avro-1.12.2' 'weather.avro' ).
	schema := file avroReadDo: [ :reader | reader schema ].
	self assert: (schema inspectionTree: builder) roots size equals: 1.
	self assert: (schema inspectionJson: builder) text equals: schema prettyJsonString.
	self assert: (file inspectionAvroMetadata: builder) items size equals: 2.
	self assert: (file inspectionAvroRecords: builder) layout children size equals: 2.
	self assert: (file avroReadDo: [ :reader | reader next inspectionFields: builder ]) items size equals: 3
]

{ #category : 'tests - schemas' }
AvroInspectorTest >> testSchemaTree [

	| root node |
	root := AvroSchemaNode on: (AvroSchema fromString: '{"type":"record","name":"Node","doc":"A tree.","fields":[
{"name":"label","type":["null","string"],"default":null,"doc":"What it says."},
{"name":"children","type":{"type":"array","items":"Node"}},
{"name":"day","type":{"type":"int","logicalType":"date"}},
{"name":"key","type":{"type":"fixed","name":"Key","size":4}},
{"name":"kind","type":{"type":"enum","name":"Kind","symbols":["A","B"]}},
{"name":"sizes","type":{"type":"map","values":"int"}}]}').
	self assert: root typeText equals: 'record Node'.
	self assert: root doc equals: 'A tree.'.
	self
		assert: (root children collect: [ :each | each typeText ])
		equals: #( 'null or string' 'array of record Node' 'date (int)' 'fixed Key of 4 bytes' 'enum Kind: A, B' 'map of int' ).
	self assert: root children first defaultText equals: 'null'.
	self assert: root children first doc equals: 'What it says.'.
	self assert: (root children first children collect: [ :each | each name ]) equals: #( 'null' 'string' ).
	self assert: root children last children first name equals: '{}'.
	node := root children second children first.
	self assert: node name equals: '[]'.
	self assert: node children size equals: 6
]

{ #category : 'tests - files' }
AvroInspectorTest >> testValuesThatAreNoRecords [

	| file preview |
	file := FileSystem memory / 'numbers.avro'.
	file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer | writer nextPutAll: #( 1 2 3 ) ].
	preview := AvroFilePreview on: file.
	self assert: (preview columns collect: [ :each | each key ]) equals: #( 'Value' ).
	self assert: (preview columns first value value: 3) equals: '3'
]
