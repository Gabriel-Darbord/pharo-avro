Extension { #name : 'AvroRecordSchema' }

{ #category : '*Avro-Inspector' }
AvroRecordSchema >> inspectorNodes [

	^ fields collect: [ :each | AvroSchemaNode field: each ]
]

{ #category : '*Avro-Inspector' }
AvroRecordSchema >> inspectorText [

	^ 'record ' , fullName
]
