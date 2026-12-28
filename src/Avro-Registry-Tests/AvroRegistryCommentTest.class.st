"
I run the examples in the comments of the client for a schema registry. The registry that they ask is an AvroFakeRegistry.
"
Class {
	#name : 'AvroRegistryCommentTest',
	#superclass : 'AvroCommentTest',
	#instVars : [
		'fake'
	],
	#category : 'Avro-Registry-Tests-Documentation',
	#package : 'Avro-Registry-Tests',
	#tag : 'Documentation'
}

{ #category : 'helpers' }
AvroRegistryCommentTest >> packageNames [

	^ #( 'Avro-Registry' )
]

{ #category : 'helpers' }
AvroRegistryCommentTest >> scriptFor: anExample [

	^ anExample copyReplaceAll: '8081' with: fake port asString
]

{ #category : 'running' }
AvroRegistryCommentTest >> setUp [

	super setUp.
	fake := AvroFakeRegistry new.
	fake start
]

{ #category : 'running' }
AvroRegistryCommentTest >> tearDown [

	fake ifNotNil: [ fake stop ].
	super tearDown
]
