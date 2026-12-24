"
I am signalled when the schema of a reader cannot read data that was written with another schema. My incompatibilities have all reasons.

```
[ (AvroSchema fromString: '""int""') readerOf: (AvroSchema fromString: '""string""') ]
	on: AvroResolutionError
	do: [ :error | error incompatibilities ]
```
"
Class {
	#name : 'AvroResolutionError',
	#superclass : 'AvroDecodeError',
	#instVars : [
		'incompatibilities'
	],
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}

{ #category : 'signalling' }
AvroResolutionError class >> signalAll: aCollection at: aPlace [
	"The text has all reasons, one after the other."

	^ self new
		  incompatibilities: aCollection;
		  place: aPlace;
		  signal: 'the data cannot be read with this schema: ' , ('; ' join: (aCollection collect: [ :each | each text ]))
]

{ #category : 'accessing' }
AvroResolutionError >> incompatibilities [

	^ incompatibilities
]

{ #category : 'accessing' }
AvroResolutionError >> incompatibilities: aCollection [

	incompatibilities := aCollection
]
