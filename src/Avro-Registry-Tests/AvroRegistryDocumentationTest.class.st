"
I run the examples in docs/registry.md. The registry that they ask is an AvroFakeRegistry.
"
Class {
	#name : 'AvroRegistryDocumentationTest',
	#superclass : 'AvroDocumentationTest',
	#instVars : [
		'fake'
	],
	#category : 'Avro-Registry-Tests-Documentation',
	#package : 'Avro-Registry-Tests',
	#tag : 'Documentation'
}

{ #category : 'helpers' }
AvroRegistryDocumentationTest >> examplesIn: aFileReference [

	^ (super examplesIn: aFileReference) collect: [ :each | each copyReplaceAll: '8081' with: fake port asString ]
]

{ #category : 'helpers' }
AvroRegistryDocumentationTest >> minimumNumberOfResults [

	^ 10
]

{ #category : 'helpers' }
AvroRegistryDocumentationTest >> pages [

	^ { (AvroRepository directory / 'docs' / 'registry.md') }
]

{ #category : 'running' }
AvroRegistryDocumentationTest >> setUp [

	super setUp.
	fake := AvroFakeRegistry new.
	fake start
]

{ #category : 'running' }
AvroRegistryDocumentationTest >> tearDown [

	fake ifNotNil: [ fake stop ].
	super tearDown
]
