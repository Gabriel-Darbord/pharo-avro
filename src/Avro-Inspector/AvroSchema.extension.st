Extension { #name : 'AvroSchema' }

{ #category : '*Avro-Inspector' }
AvroSchema >> inspectionJson: aBuilder [

	<inspectorPresentationOrder: 1 title: 'JSON'>
	^ aBuilder newText
		  text: self prettyJsonString;
		  beNotEditable;
		  yourself
]

{ #category : '*Avro-Inspector' }
AvroSchema >> inspectionTree: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Schema'>
	^ aBuilder newTreeTable
		  beResizable;
		  addColumn: ((SpStringTableColumn title: 'Name' evaluated: [ :each | each name ])
				   beExpandable;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'Type' evaluated: [ :each | each typeText ]);
		  addColumn: (SpStringTableColumn title: 'Default' evaluated: [ :each | each defaultText ]);
		  addColumn: (SpStringTableColumn title: 'Documentation' evaluated: [ :each | each doc ]);
		  roots: { (AvroSchemaNode on: self) };
		  children: [ :each | each children ];
		  expandRoots;
		  yourself
]

{ #category : '*Avro-Inspector' }
AvroSchema >> inspectorNodes [
	"The lines below me in the tree of the inspector."

	^ #(  )
]

{ #category : '*Avro-Inspector' }
AvroSchema >> inspectorText [
	"What the inspector says about my type on one line."

	^ self attributes at: 'logicalType' ifPresent: [ :type | '{1} ({2})' format: { type. self branchName } ] ifAbsent: [ self branchName ]
]
