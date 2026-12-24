Extension { #name : 'FileReference' }

{ #category : '*Avro-Inspector' }
FileReference >> inspectionAvroMetadata: aBuilder [

	<inspectorPresentationOrder: -8 title: 'Metadata'>
	^ aBuilder newTable
		  beResizable;
		  addColumn: (SpStringTableColumn title: 'Name' evaluated: [ :each | each key ]);
		  addColumn: (SpStringTableColumn title: 'Value' evaluated: [ :each | each value ]);
		  items: (AvroFilePreview on: self) metadataRows;
		  yourself
]

{ #category : '*Avro-Inspector' }
FileReference >> inspectionAvroMetadataContext: aContext [

	aContext active: self isAvroFile
]

{ #category : '*Avro-Inspector' }
FileReference >> inspectionAvroRecords: aBuilder [

	<inspectorPresentationOrder: -10 title: 'Records'>
	| preview table |
	preview := AvroFilePreview on: self.
	table := aBuilder newTable.
	table beResizable.
	preview columns do: [ :each | table addColumn: (SpStringTableColumn title: each key evaluated: each value) ].
	table items: preview records.
	^ aBuilder newPresenter
		  layout: (SpBoxLayout newTopToBottom
				   add: table;
				   add: (aBuilder newLabel
						    label: preview summary;
						    yourself)
				   expand: false;
				   yourself);
		  yourself
]

{ #category : '*Avro-Inspector' }
FileReference >> inspectionAvroRecordsContext: aContext [

	aContext active: self isAvroFile
]

{ #category : '*Avro-Inspector' }
FileReference >> inspectionAvroSchema: aBuilder [

	<inspectorPresentationOrder: -9 title: 'Schema'>
	^ (self avroReadDo: [ :reader | reader schema ]) inspectionTree: aBuilder
]

{ #category : '*Avro-Inspector' }
FileReference >> inspectionAvroSchemaContext: aContext [

	aContext active: self isAvroFile
]

{ #category : '*Avro-Inspector' }
FileReference >> isAvroFile [
	"Say whether the inspector shows me as an Avro file. I look at the name and at the first bytes."

	^ self extension = 'avro' and: [
			  self isFile and: [ (self binaryReadStreamDo: [ :stream | stream next: AvroFileReader magic size ]) = AvroFileReader magic ] ]
]
