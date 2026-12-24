Extension { #name : 'AvroMapSchema' }

{ #category : '*Avro-Inspector' }
AvroMapSchema >> inspectorNodes [

	^ { (AvroSchemaNode name: '{}' schema: values) }
]

{ #category : '*Avro-Inspector' }
AvroMapSchema >> inspectorText [

	^ 'map of ' , values inspectorText
]
