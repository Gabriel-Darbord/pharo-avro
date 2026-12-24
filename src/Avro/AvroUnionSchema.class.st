"
My value is a value of one of my branches.

When I write, I take the branch that fits the value best. When two branches fit equally well I signal an error, and an AvroBranch says which one is meant. When I read, I answer the value alone, or an AvroBranch if the decoder keeps branches.

```
| schema |
schema := AvroSchema fromString: '[""null"",
	{""type"":""fixed"",""name"":""A"",""size"":1},
	{""type"":""fixed"",""name"":""B"",""size"":1}]'.
schema encode: (AvroBranch named: 'B' value: #[ 7 ])
```
"
Class {
	#name : 'AvroUnionSchema',
	#superclass : 'AvroSchema',
	#instVars : [
		'branches',
		'onlyBranch',
		'onlyIndex'
	],
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroUnionSchema class >> typeName [
	^ 'union'
]

{ #category : 'accessing' }
AvroUnionSchema >> branchNames [

	^ ', ' join: (branches collect: [ :each | each branchName ])
]

{ #category : 'accessing' }
AvroUnionSchema >> branches [

	^ branches
]

{ #category : 'accessing' }
AvroUnionSchema >> branches: anArray [
	"A union of null and one more type is so common that I remember that type."

	| others |
	branches := anArray.
	others := anArray reject: [ :each | each isNull ].
	others size = 1 ifTrue: [
			onlyBranch := others first.
			onlyIndex := anArray identityIndexOf: onlyBranch ]
]

{ #category : 'enumerating' }
AvroUnionSchema >> children [

	^ branches
]

{ #category : 'writing' }
AvroUnionSchema >> indexOfBranchFor: aValue in: anEncoder [
	"Answer the position of the branch that fits best."

	| best bestRank isTie |
	best := bestRank := 0.
	isTie := false.
	branches withIndexDo: [ :each :index |
			| rank |
			rank := each rankOf: aValue in: anEncoder.
			rank > bestRank
				ifTrue: [
						best := index.
						bestRank := rank.
						isTie := false ]
				ifFalse: [ (rank > 0 and: [ rank = bestRank ]) ifTrue: [ isTie := true ] ] ].
	best = 0 ifTrue: [ ^ anEncoder fail: aValue isNot: 'a value of the union of ' , self branchNames ].
	isTie ifTrue: [
			^ anEncoder fail:
				  ('the value fits more than one type of the union of {1}: an AvroBranch says which one is meant' format: { self branchNames }) ].
	^ best
]

{ #category : 'accessing' }
AvroUnionSchema >> indexOfBranchNamed: aName [
	"Answer the position of the branch, or 0. A name without its namespace is enough when only one branch has it."

	| matches |
	branches withIndexDo: [ :each :index | each branchName = aName ifTrue: [ ^ index ] ].
	matches := (1 to: branches size) select: [ :index |
			           | branch |
			           branch := branches at: index.
			           branch isNamed and: [ branch name = aName ] ].
	^ matches size = 1
		  ifTrue: [ matches first ]
		  ifFalse: [ 0 ]
]

{ #category : 'testing' }
AvroUnionSchema >> isUnion [
	^ true
]

{ #category : 'converting' }
AvroUnionSchema >> jsonWith: aPrinter [
	^ aPrinter jsonOfUnion: self
]

{ #category : 'reading' }
AvroUnionSchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroUnionSchema >> plainRankOf: aValue in: anEncoder [
	"A union cannot be a branch of another one."

	^ self shouldNotImplement
]

{ #category : 'reading' }
AvroUnionSchema >> readBranchFrom: aDecoder [

	^ branches at: (self readIndexFrom: aDecoder)
]

{ #category : 'reading' }
AvroUnionSchema >> readIndexFrom: aDecoder [
	"Answer the position of the branch, from 1."

	| index |
	index := aDecoder readLong.
	^ (index between: 0 and: branches size - 1)
		  ifTrue: [ index + 1 ]
		  ifFalse: [
				  aDecoder fail: ('the union has {1} types, and none has the index {2}' format: {
							   branches size.
							   index }) ]
]

{ #category : 'reading' }
AvroUnionSchema >> readJsonFrom: aDecoder [

	| branch |
	branch := self readBranchFrom: aDecoder.
	^ branch isNull ifFalse: [
			  OrderedDictionary new
				  at: branch branchName put: (branch readJsonFrom: aDecoder);
				  yourself ]
]

{ #category : 'reading' }
AvroUnionSchema >> readPlainFrom: aDecoder [

	| branch value |
	branch := self readBranchFrom: aDecoder.
	value := branch readFrom: aDecoder.
	^ (aDecoder keepsBranches and: [ branch isNull not ])
		  ifTrue: [ AvroBranch named: branch branchName value: value ]
		  ifFalse: [ value ]
]

{ #category : 'reading' }
AvroUnionSchema >> skipIn: aDecoder [

	(self readBranchFrom: aDecoder) skipIn: aDecoder
]

{ #category : 'writing' }
AvroUnionSchema >> writeBranch: anAvroBranch on: anEncoder [

	| index |
	index := self indexOfBranchNamed: anAvroBranch name.
	index = 0 ifTrue: [
			^ anEncoder fail: ('the union has no type "{1}", only {2}' format: {
						   anAvroBranch name.
						   self branchNames }) ].
	anEncoder writeLong: index - 1.
	(branches at: index) write: anAvroBranch value on: anEncoder
]

{ #category : 'writing' }
AvroUnionSchema >> writeJson: aJsonValue on: anEncoder [

	anEncoder encodeJson: aJsonValue asUnion: self
]

{ #category : 'writing' }
AvroUnionSchema >> writePlain: aValue on: anEncoder [

	| index |
	(aValue isKindOf: AvroBranch) ifTrue: [ ^ self writeBranch: aValue on: anEncoder ].
	index := (aValue isNotNil and: [ onlyBranch isNotNil ])
		         ifTrue: [ onlyIndex ]
		         ifFalse: [ self indexOfBranchFor: aValue in: anEncoder ].
	anEncoder writeLong: index - 1.
	(branches at: index) write: aValue on: anEncoder
]
