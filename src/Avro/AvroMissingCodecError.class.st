"
I am signalled when a file is packed with a codec that is not there. My text says which group of BaselineOfAvro to load, or that the specification does not have the codec.

```
[ AvroCodec named: 'lz4' ] on: AvroMissingCodecError do: [ :error | error messageText ]
```
"
Class {
	#name : 'AvroMissingCodecError',
	#superclass : 'AvroError',
	#instVars : [
		'codecName'
	],
	#category : 'Avro-Errors',
	#package : 'Avro',
	#tag : 'Errors'
}

{ #category : 'signalling' }
AvroMissingCodecError class >> signalFor: aString [

	^ self new
		  codecName: aString;
		  signal: ('the codec "{1}" is not there: {2}' format: {
						   aString.
						   (AvroCodec hintFor: aString) })
]

{ #category : 'accessing' }
AvroMissingCodecError >> codecName [

	^ codecName
]

{ #category : 'accessing' }
AvroMissingCodecError >> codecName: aString [

	codecName := aString
]
