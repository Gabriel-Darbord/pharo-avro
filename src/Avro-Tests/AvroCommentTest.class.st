"
I run the examples in the comments of the classes.
"
Class {
	#name : 'AvroCommentTest',
	#superclass : 'TestCase',
	#instVars : [
		'classesBefore',
		'packageBefore'
	],
	#category : 'Avro-Tests-Documentation',
	#package : 'Avro-Tests',
	#tag : 'Documentation'
}

{ #category : 'helpers' }
AvroCommentTest >> examplePackage [
	"The example of AvroClassMaker makes a class in this package. Answer nil when it is not there."

	^ self packageOrganizer packageNamed: 'Example-Records' ifAbsent: [ nil ]
]

{ #category : 'helpers' }
AvroCommentTest >> examplesOf: aClass [

	| parts |
	parts := aClass comment splitOn: '```'.
	^ (2 to: parts size - 1 by: 2) collect: [ :index | parts at: index ]
]

{ #category : 'helpers' }
AvroCommentTest >> packageNames [

	^ #( 'Avro' 'Avro-Inspector' )
]

{ #category : 'helpers' }
AvroCommentTest >> scriptFor: anExample [
	"Answer what to evaluate."

	^ anExample
]

{ #category : 'running' }
AvroCommentTest >> setUp [

	super setUp.
	packageBefore := self examplePackage.
	classesBefore := packageBefore ifNil: [ #(  ) ] ifNotNil: [ :package | package definedClasses asArray ]
]

{ #category : 'running' }
AvroCommentTest >> tearDown [
	"Remove what the examples made, and nothing that was there before."

	self examplePackage ifNotNil: [ :package |
			package definedClasses asArray reject: [ :each | classesBefore includes: each ] thenDo: [ :each | each removeFromSystem ].
			packageBefore ifNil: [ package removeFromSystem ] ].
	super tearDown
]

{ #category : 'tests' }
AvroCommentTest >> testEachClassHasExamplesThatRun [

	self packageNames do: [ :name |
			(self packageOrganizer packageNamed: name) definedClasses do: [ :class |
					| examples |
					examples := self examplesOf: class.
					self assert: examples isNotEmpty description: class name , ' has no example'.
					examples do: [ :each |
							[ class compiler evaluate: (self scriptFor: each) ]
								on: Error
								do: [ :error |
										self fail: ('the example of {1}: {2}' format: {
													 class name.
													 error description }) ] ] ] ]
]
