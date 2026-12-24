Extension { #name : 'AvroArraySchema' }

{ #category : '*Avro-Inspector' }
AvroArraySchema >> inspectorNodes [

	^ { (AvroSchemaNode name: '[]' schema: items) }
]

{ #category : '*Avro-Inspector' }
AvroArraySchema >> inspectorText [

	^ 'array of ' , items inspectorText
]
