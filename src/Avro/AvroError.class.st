"
I am the root of the errors that this library signals.

My place names the part of the schema or of the record that is wrong, for example '/fields/2/type' in a schema or 'address.streets[3]' in a record. It is nil when the error concerns the whole input.

```
[ (AvroSchema fromString: '""int""') encode: 'one' ]
	on: AvroError
	do: [ :error | error messageText ]
```
"
Class {
	#name : 'AvroError',
	#superclass : 'Error',
	#instVars : [
		'place'
	],
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}

{ #category : 'signalling' }
AvroError class >> signal: aString at: aPlace [

	^ self new
		  place: aPlace;
		  signal: aString
]

{ #category : 'accessing' }
AvroError >> messageText [

	| reason |
	reason := self reason.
	^ place isEmptyOrNil
		  ifTrue: [ reason ]
		  ifFalse: [ place , ': ' , (reason ifNil: [ self class name ]) ]
]

{ #category : 'accessing' }
AvroError >> place [

	^ place
]

{ #category : 'accessing' }
AvroError >> place: aString [

	place := aString
]

{ #category : 'accessing' }
AvroError >> reason [
	"What is wrong, without the place."

	^ super messageText
]
