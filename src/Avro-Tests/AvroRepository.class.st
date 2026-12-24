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
AvroRepository class >> jsonAt: aPath [

	^ AvroJsonReader parse: (self textAt: aPath)
]

{ #category : 'accessing' }
AvroRepository class >> textAt: aPath [

	^ (self dataAt: aPath) utf8Decoded
]
