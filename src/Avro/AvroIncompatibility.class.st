"
I am one reason why a schema cannot read the data of another one.

My kind is a symbol: #type, #name, #fixedSize, #enumSymbols, #missingDefault, #unionBranch or #decimal. My place is the path to the value in the schema of the reader, with [] for the elements of an array and {} for those of a map. My reason is a sentence.

```
((AvroSchema fromString: '""int""') incompatibilitiesWith: (AvroSchema fromString: '""string""')) first reason
```
"
Class {
	#name : 'AvroIncompatibility',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'place',
		'reason'
	],
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'instance creation' }
AvroIncompatibility class >> kind: aSymbol place: aString reason: aReason [

	^ self new
		  setKind: aSymbol place: aString reason: aReason;
		  yourself
]

{ #category : 'accessing' }
AvroIncompatibility >> kind [

	^ kind
]

{ #category : 'accessing' }
AvroIncompatibility >> place [
	"The path in the schema of the reader, which is empty for the schema itself."

	^ place
]

{ #category : 'printing' }
AvroIncompatibility >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self text;
		nextPut: $)
]

{ #category : 'accessing' }
AvroIncompatibility >> reason [

	^ reason
]

{ #category : 'initialization' }
AvroIncompatibility >> setKind: aSymbol place: aString reason: aReason [

	kind := aSymbol.
	place := aString.
	reason := aReason
]

{ #category : 'accessing' }
AvroIncompatibility >> text [

	^ place isEmpty
		  ifTrue: [ reason ]
		  ifFalse: [
				  '{1}: {2}' format: {
						  place.
						  reason } ]
]
