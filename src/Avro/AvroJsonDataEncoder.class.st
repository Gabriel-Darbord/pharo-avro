"
I turn the JSON form of a value into its bytes. In this form a value of a union has the name of its branch: {""string"":""Ada""}.

```
AvroJsonDataEncoder new
	encodeJson: { 'string' -> 'Ada' } asDictionary as: (AvroSchema fromString: '[""null"",""string""]');
	contents
```
"
Class {
	#name : 'AvroJsonDataEncoder',
	#superclass : 'AvroEncoder',
	#category : 'Avro-Binary',
	#package : 'Avro',
	#tag : 'Binary'
}

{ #category : 'encoding' }
AvroJsonDataEncoder >> encodeJson: aJsonValue as: aSchema [

	aSchema writeJson: aJsonValue on: self
]

{ #category : 'encoding' }
AvroJsonDataEncoder >> encodeJson: aJsonValue asUnion: aUnionSchema [
	"The value is null, or an object whose only key is the name of the branch."

	| index |
	aJsonValue ifNil: [
			index := aUnionSchema indexOfBranchNamed: 'null'.
			index = 0 ifTrue: [ ^ self fail: 'the union has no null' ].
			^ self writeLong: index - 1 ].
	(aJsonValue isDictionary and: [ aJsonValue size = 1 ]) ifFalse: [
		^ self fail: aJsonValue isNot: 'a value of a union, which is null or an object with the name of the type as its only key' ].
	index := aUnionSchema indexOfBranchNamed: aJsonValue keys first.
	index = 0 ifTrue: [ ^ self fail: ('the union has no type "{1}"' format: { aJsonValue keys first }) ].
	self writeLong: index - 1.
	self encodeJson: aJsonValue values first as: (aUnionSchema branches at: index)
]

{ #category : 'encoding' }
AvroJsonDataEncoder >> encodeMissingField: aField [

	^ self fail: ('the field "{1}" has no value' format: { aField name })
]

{ #category : 'error handling' }
AvroJsonDataEncoder >> errorClass [

	^ AvroDecodeError
]
