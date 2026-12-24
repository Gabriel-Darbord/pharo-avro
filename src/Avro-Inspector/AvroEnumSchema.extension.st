Extension { #name : 'AvroEnumSchema' }

{ #category : '*Avro-Inspector' }
AvroEnumSchema >> inspectorText [

	^ 'enum {1}: {2}' format: {
			  fullName.
			  (', ' join: symbols) }
]
