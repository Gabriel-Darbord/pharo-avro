"
I am the root of what reads and writes the binary form of Avro. I keep the bytes, my position in them, and the path from the record to the value that I am at: an error needs it for its place, and a value that contains itself is stopped by its length.

maximumDepth is the number of records, arrays and maps that can be inside each other. It is 10000 at first.

```
(AvroDecoder on: #[ 2 ]) maximumDepth
```
"
Class {
	#name : 'AvroCoder',
	#superclass : 'Object',
	#instVars : [
		'bytes',
		'position',
		'nodes',
		'places',
		'depth',
		'maximumDepth',
		'mapper'
	],
	#category : 'Avro-Binary',
	#package : 'Avro',
	#tag : 'Binary'
}

{ #category : 'place' }
AvroCoder >> enter: aNode [
	"Go into a value that has parts. The node knows how to print the place of a part."

	depth := depth + 1.
	depth > nodes size ifTrue: [ self growPath ].
	nodes at: depth put: aNode.
	places at: depth put: nil
]

{ #category : 'error handling' }
AvroCoder >> errorClass [

	^ self subclassResponsibility
]

{ #category : 'error handling' }
AvroCoder >> fail: aReason [

	^ self errorClass signal: aReason at: self place
]

{ #category : 'error handling' }
AvroCoder >> fail: aValue isNot: aDescription [
	"Say that a value does not fit. A foreign object may print a long text, so I cut it."

	^ self fail: ('{1}, which is of class {2}, is not {3}' format: {
				   (aValue printString truncateWithElipsisTo: 60).
				   aValue class name.
				   aDescription })
]

{ #category : 'private' }
AvroCoder >> growPath [

	| size |
	depth > maximumDepth ifTrue: [
			depth := 0.
			^ self fail: ('there are more than {1} values inside each other' format: { maximumDepth }) ].
	size := nodes size * 2 min: maximumDepth.
	nodes := nodes grownBy: size - nodes size.
	places := places grownBy: size - places size
]

{ #category : 'initialization' }
AvroCoder >> initialize [

	super initialize.
	nodes := Array new: 16.
	places := Array new: 16.
	depth := 0.
	maximumDepth := 10000
]

{ #category : 'place' }
AvroCoder >> leave [

	depth := depth - 1
]

{ #category : 'accessing' }
AvroCoder >> mapper: aMapper [
	"Work with objects of the classes that the AvroMapper has. Without one, a record is an AvroRecord."

	mapper := aMapper
]

{ #category : 'mapping' }
AvroCoder >> mappingOf: aRecordSchema [
	"Answer the AvroMapping of the record, or nil."

	^ mapper ifNotNil: [ mapper mappingOf: aRecordSchema ]
]

{ #category : 'accessing' }
AvroCoder >> maximumDepth [

	^ maximumDepth
]

{ #category : 'accessing' }
AvroCoder >> maximumDepth: anInteger [
	"How many records, arrays and maps can be inside each other."

	maximumDepth := anInteger.
	nodes := Array new: (anInteger min: 16).
	places := Array new: nodes size
]

{ #category : 'place' }
AvroCoder >> place [
	"Answer the path to the current value, such as 'address.streets[3]'."

	| text |
	text := String streamContents: [ :stream |
		        1 to: depth do: [ :index | (places at: index) ifNotNil: [ :place | (nodes at: index) printPlace: place on: stream ] ] ].
	^ (text beginsWith: '.')
		  ifTrue: [ text allButFirst ]
		  ifFalse: [ text ]
]

{ #category : 'place' }
AvroCoder >> place: anObject [
	"Say which part of the value comes now: its index or its key."

	places at: depth put: anObject
]
