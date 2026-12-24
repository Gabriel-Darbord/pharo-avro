Extension { #name : 'AvroRecord' }

{ #category : '*Avro-Inspector' }
AvroRecord >> inspectionFields: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Fields'>
	^ aBuilder newTable
		  beResizable;
		  addColumn: (SpStringTableColumn title: 'Field' evaluated: [ :each | each key ]);
		  addColumn: (SpStringTableColumn title: 'Value' evaluated: [ :each | each value printString ]);
		  items: self asDictionary associations;
		  yourself
]
