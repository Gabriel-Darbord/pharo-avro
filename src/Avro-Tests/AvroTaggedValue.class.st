"
I turn values into JSON that keeps their types, and back. python/values.py of the repository does the same, so that a value in Pharo can be compared with one in Python. Its comment has the list of the tags.

```
AvroTaggedValue tag: #[ 0 255 ]
```
"
Class {
	#name : 'AvroTaggedValue',
	#superclass : 'Object',
	#category : 'Avro-Tests-Resources',
	#package : 'Avro-Tests',
	#tag : 'Resources'
}

{ #category : 'private' }
AvroTaggedValue class >> bitsOf: aFloat [

	^ aFloat isNaN
		  ifTrue: [ 'nan' ]
		  ifFalse: [
				  | bytes |
				  bytes := ByteArray new: 8.
				  bytes float64AtOffset: 0 put: aFloat.
				  bytes reversed hex ]
]

{ #category : 'private' }
AvroTaggedValue class >> is: aString before: anotherString [
	"Python sorts by the numbers of the characters."

	1 to: (aString size min: anotherString size) do: [ :index |
			| one other |
			one := (aString at: index) asInteger.
			other := (anotherString at: index) asInteger.
			one = other ifFalse: [ ^ one < other ] ].
	^ aString size <= anotherString size
]

{ #category : 'converting' }
AvroTaggedValue class >> tag: aValue [

	(aValue isNil or: [ aValue isInteger or: [ aValue == true or: [ aValue == false ] ] ]) ifTrue: [ ^ aValue ].
	aValue isString ifTrue: [ ^ aValue asString ].
	aValue isFloat ifTrue: [ ^ self tag: 'float' with: (self bitsOf: aValue) ].
	(aValue isKindOf: ByteArray) ifTrue: [ ^ self tag: 'bytes' with: aValue hex ].
	(aValue isKindOf: AvroRecord) ifTrue: [ ^ self tagDictionary: aValue asDictionary ].
	aValue isDictionary ifTrue: [ ^ self tagDictionary: aValue ].
	aValue isArray ifTrue: [
			^ (aValue size > 100 and: [ aValue allSatisfy: [ :each | each isNil ] ])
				  ifTrue: [ self tag: 'nulls' with: aValue size ]
				  ifFalse: [ aValue collect: [ :each | self tag: each ] ] ].
	^ self error: ('no tag for {1}' format: { aValue class name })
]

{ #category : 'private' }
AvroTaggedValue class >> tag: aName with: aJsonValue [

	^ OrderedDictionary with: aName -> aJsonValue
]

{ #category : 'private' }
AvroTaggedValue class >> tagDictionary: aDictionary [

	| keys |
	keys := aDictionary keys asArray sorted: [ :one :other | self is: one before: other ].
	^ self tag: 'map' with: (keys collect: [ :each |
				   {
					   each asString.
					   (self tag: (aDictionary at: each)) } ])
]

{ #category : 'converting' }
AvroTaggedValue class >> untag: aJsonValue [

	| kind content |
	aJsonValue isArray ifTrue: [ ^ aJsonValue collect: [ :each | self untag: each ] ].
	aJsonValue isDictionary ifFalse: [ ^ aJsonValue ].
	kind := aJsonValue keys first.
	content := aJsonValue at: kind.
	kind = 'float' ifTrue: [
			^ content = 'nan'
				  ifTrue: [ Float nan ]
				  ifFalse: [ (ByteArray readHexFrom: content) reversed float64AtOffset: 0 ] ].
	kind = 'bytes' ifTrue: [ ^ ByteArray readHexFrom: content ].
	kind = 'map' ifTrue: [ ^ (content collect: [ :each | each first -> (self untag: each second) ]) asDictionary ].
	kind = 'nulls' ifTrue: [ ^ Array new: content ].
	^ self error: ('no value for {1}' format: { kind })
]
