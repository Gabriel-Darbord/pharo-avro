"
I find the files of the repository that are not code: the data that Avro shares between its implementations, and the cases from the tests of the Python package.

```
(AvroRepository dataAt: #( 'avro-1.12.2' 'weather.avro' )) size
```
"
Class {
	#name : 'AvroRepository',
	#superclass : 'Object',
	#category : 'Avro-Tests-Resources',
	#package : 'Avro-Tests',
	#tag : 'Resources'
}

{ #category : 'damaging' }
AvroRepository class >> damage: aByteArray with: aRandom [
	"Answer a copy in which up to three pieces of bytes are missing, added or, most of the time, changed. A changed piece keeps its length, so that the data after it can still be read."

	| bytes |
	bytes := aByteArray copy.
	(aRandom nextInteger: 3) timesRepeat: [
			| start length kind piece |
			start := aRandom nextInteger: bytes size + 1.
			length := (aRandom nextInteger: 4) min: bytes size + 1 - start.
			piece := (1 to: length) collect: [ :each | self damagedByteWith: aRandom ] as: ByteArray.
			kind := aRandom nextInteger: 12.
			kind = 1 ifTrue: [ piece := #[  ] ].
			kind = 2 ifTrue: [ length := 0 ].
			bytes := (bytes first: start - 1) , piece , (bytes allButFirst: start - 1 + length) ].
	^ bytes
]

{ #category : 'damaging' }
AvroRepository class >> damagedByteWith: aRandom [
	"Bytes at the borders of the numbers hurt the most."

	^ (aRandom nextInteger: 3) = 1
		  ifTrue: [ #( 0 1 2 127 128 129 254 255 ) atRandom: aRandom ]
		  ifFalse: [ (aRandom nextInteger: 256) - 1 ]
]

{ #category : 'accessing' }
AvroRepository class >> dataAt: aPath [

	^ (self fileAt: aPath) binaryReadStreamDo: [ :stream | stream upToEnd ]
]

{ #category : 'accessing' }
AvroRepository class >> directory [
	"Loading keeps no file of the repository but the packages, so I look for the directory they come from: the clone when Iceberg has one, else the directory that Metacello loaded."

	| registration description |
	(IceRepository registeredRepositoryIncludingPackage: self package) ifNotNil: [ :repository |
		repository location ifNotNil: [ :location | ^ location ] ].
	registration := MetacelloProjectRegistration
		                registrationForClassNamed: 'BaselineOfAvro'
		                ifAbsent: [ ^ self error: 'Avro was not loaded with its baseline: where is its repository?' ].
	description := registration repositoryDescriptions first.
	(#( 'tonel' 'filetree' ) includes: (description copyUpTo: $:)) ifFalse: [
		^ self error: ('{1} is no directory' format: { description }) ].
	^ ((description copyAfter: $:) withoutPrefix: '//') asFileReference parent
]

{ #category : 'accessing' }
AvroRepository class >> fileAt: aPath [
	"The path is an Array of names, from the data directory of the repository."

	| file |
	file := aPath inject: self directory / 'data' into: [ :parent :each | parent / each ].
	file exists ifFalse: [ ^ self error: ('there is no file {1}' format: { file fullName }) ].
	^ file
]

{ #category : 'accessing' }
AvroRepository class >> fileWithUnknownCodec [
	"A file in memory whose codec nobody has: its header names the codec 'nobody', which has as many letters as 'snappy'."

	| file |
	file := FileSystem memory / 'unknown-codec.avro'.
	file binaryWriteStreamDo: [ :stream |
			stream nextPutAll:
				((self dataAt: #( 'avro-1.12.2' 'weather-snappy.avro' )) asString copyReplaceAll: 'snappy' with: 'nobody') asByteArray ].
	^ file
]

{ #category : 'accessing' }
AvroRepository class >> jsonAt: aPath [

	^ AvroJsonReader parse: (self textAt: aPath)
]

{ #category : 'accessing' }
AvroRepository class >> textAt: aPath [

	^ (self dataAt: aPath) utf8Decoded
]
