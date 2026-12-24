"
My values are true and false, in one byte.

```
(AvroSchema fromString: '""boolean""') decode: #[ 1 ]
```
"
Class {
	#name : 'AvroBooleanSchema',
	#superclass : 'AvroPrimitiveSchema',
	#category : 'Avro-Schemas',
	#package : 'Avro',
	#tag : 'Schemas'
}

{ #category : 'accessing' }
AvroBooleanSchema class >> typeName [
	^ 'boolean'
]

{ #category : 'testing' }
AvroBooleanSchema >> accepts: aValue [

	^ aValue == true or: [ aValue == false ]
]

{ #category : 'reading' }
AvroBooleanSchema >> minimumSize [

	^ 1
]

{ #category : 'writing' }
AvroBooleanSchema >> plainRankOf: aValue in: anEncoder [

	^ (self accepts: aValue)
		  ifTrue: [ 4 ]
		  ifFalse: [ 0 ]
]

{ #category : 'reading' }
AvroBooleanSchema >> readPlainFrom: aDecoder [

	^ aDecoder readBoolean
]

{ #category : 'reading' }
AvroBooleanSchema >> skipIn: aDecoder [

	aDecoder readBoolean
]

{ #category : 'writing' }
AvroBooleanSchema >> writePlain: aValue on: anEncoder [

	(self accepts: aValue) ifFalse: [ ^ anEncoder fail: aValue isNot: 'true or false' ].
	anEncoder writeBoolean: aValue
]
