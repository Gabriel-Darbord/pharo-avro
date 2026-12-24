"
I read a value that belongs to one type of a union of the reader. It becomes an AvroBranch when the decoder keeps branches.

```
((AvroSchema fromString: '[""null"",""string""]') readerOf: (AvroSchema fromString: '""string""')) decode: #[ 2 65 ]
```
"
Class {
	#name : 'AvroResolvedBranch',
	#superclass : 'AvroResolvedSchema',
	#instVars : [
		'type'
	],
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'reading' }
AvroResolvedBranch >> readPlainFrom: aDecoder [

	| value |
	value := type readFrom: aDecoder.
	^ (aDecoder keepsBranches and: [ readerSchema isNull not ])
		  ifTrue: [ AvroBranch named: readerSchema branchName value: value ]
		  ifFalse: [ value ]
]

{ #category : 'accessing' }
AvroResolvedBranch >> type [

	^ type
]

{ #category : 'accessing' }
AvroResolvedBranch >> type: aSchema [

	type := aSchema
]
