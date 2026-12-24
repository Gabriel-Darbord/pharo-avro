"
I pack and unpack the blocks of a file. My name is in the header of the file.

A package can bring one more codec: a subclass of mine that says its codecName is found by its name.

```
(AvroCodec named: 'deflate') pack: #[ 1 1 1 1 1 1 1 1 ]
```
"
Class {
	#name : 'AvroCodec',
	#superclass : 'Object',
	#category : 'Avro-Codecs',
	#package : 'Avro',
	#tag : 'Codecs'
}

{ #category : 'accessing' }
AvroCodec class >> codecName [
	"The name of the codec in the header of a file, or nil for an abstract class."

	^ nil
]

{ #category : 'accessing' }
AvroCodec class >> hintFor: aString [
	"Say how a file with a codec that is not there can be read."

	^ self hints at: aString ifAbsent: [ 'the specification does not have it' ]
]

{ #category : 'accessing' }
AvroCodec class >> hints [

	| none |
	none := 'no library for it is known that works in Pharo 13 or later, so the file has to be written again with the codec "deflate"'.
	^ Dictionary new
		  at: 'zstandard' put: 'load the group "Zstandard" of BaselineOfAvro, which needs the C library libzstd';
		  at: 'snappy' put: none;
		  at: 'bzip2' put: none;
		  at: 'xz' put: none;
		  yourself
]

{ #category : 'instance creation' }
AvroCodec class >> named: aString [
	"Signal an AvroMissingCodecError when there is no such codec."

	^ (self allSubclasses detect: [ :each | each codecName = aString ] ifNone: [ ^ AvroMissingCodecError signalFor: aString ]) new
]

{ #category : 'accessing' }
AvroCodec class >> names [
	"The names of the codecs that are there."

	^ (self allSubclasses collect: [ :each | each codecName ] as: Array) sort
]

{ #category : 'accessing' }
AvroCodec >> name [

	^ self class codecName
]

{ #category : 'packing' }
AvroCodec >> pack: aByteArray [

	^ self subclassResponsibility
]

{ #category : 'printing' }
AvroCodec >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self name;
		nextPut: $)
]

{ #category : 'packing' }
AvroCodec >> unpack: aByteArray maximumSize: anInteger [
	"Answer the bytes that were packed. Signal an AvroError when they are damaged, and when there would be more of them than the maximum."

	^ self subclassResponsibility
]
