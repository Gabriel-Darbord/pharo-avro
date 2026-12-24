Extension { #name : 'AvroUnionSchema' }

{ #category : '*Avro-Inspector' }
AvroUnionSchema >> inspectorNodes [

	^ branches collect: [ :each | AvroSchemaNode name: each branchName schema: each ]
]

{ #category : '*Avro-Inspector' }
AvroUnionSchema >> inspectorText [

	^ ' or ' join: (branches collect: [ :each | each inspectorText ])
]
