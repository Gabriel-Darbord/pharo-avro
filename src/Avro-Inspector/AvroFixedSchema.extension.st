Extension { #name : 'AvroFixedSchema' }

{ #category : '*Avro-Inspector' }
AvroFixedSchema >> inspectorText [

	^ '{1} {2} of {3} bytes' format: {
			  (self attributes at: 'logicalType' ifAbsent: [ 'fixed' ]).
			  fullName.
			  size }
]
