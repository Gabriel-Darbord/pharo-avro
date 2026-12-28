"
I run the examples in the README and in the pages of docs.

The blocks of a page that are marked smalltalk run one after the other, and share their variables. A block that loads a project is left out. Where a page shows a result, as in

	3 + 4. ""=> 7""

I compare it with the printed value.
"
Class {
	#name : 'AvroDocumentationTest',
	#superclass : 'TestCase',
	#category : 'Avro-Tests-Documentation',
	#package : 'Avro-Tests',
	#tag : 'Documentation'
}

{ #category : 'helpers' }
AvroDocumentationTest >> examplesIn: aFileReference [

	| parts |
	parts := aFileReference contents withInternalLineEndings splitOn: '```'.
	^ (parts select: [ :each | each beginsWith: 'smalltalk' ])
		  reject: [ :each | each includesSubstring: 'Metacello' ]
		  thenCollect: [ :each | each withoutPrefix: 'smalltalk' ]
]

{ #category : 'helpers' }
AvroDocumentationTest >> minimumNumberOfResults [
	"Fewer would say that I do not find the examples."

	^ 21
]

{ #category : 'helpers' }
AvroDocumentationTest >> pages [
	"The examples of one page need a schema registry: the tests of the group Registry run them."

	| directory |
	directory := AvroRepository directory.
	^ ((directory / 'docs') files reject: [ :each | each basename = 'registry.md' ]) asArray copyWith: directory / 'README.md'
]

{ #category : 'helpers' }
AvroDocumentationTest >> resultsIn: aFileReference [
	"Answer an association for each result in the page: what it shows, and what the example gives."

	| code |
	code := '.' , String cr join: (self examplesIn: aFileReference).
	^ [ self class compiler evaluate: (self scriptFor: code) ]
		  on: Error
		  do: [ :error |
				  self fail: ('{1}: {2}' format: {
							   aFileReference basename.
							   error description }) ]
]

{ #category : 'helpers' }
AvroDocumentationTest >> scriptFor: aString [
	"The code before a result becomes a block. Its value is that of the last expression in it."

	| parts |
	parts := aString splitOn: '"=> '.
	^ String streamContents: [ :out |
			  out
				  nextPutAll: '| results ';
				  nextPutAll: (' ' join: (self variablesIn: aString));
				  nextPutAll: ' | results := OrderedCollection new. '.
			  parts allButLast doWithIndex: [ :code :index |
					  out
						  nextPutAll: 'results add: [ ';
						  nextPutAll: (index = 1
								   ifTrue: [ code ]
								   ifFalse: [ code copyAfter: $" ]);
						  nextPutAll: ' ] value printString -> ';
						  print: ((parts at: index + 1) copyUpTo: $");
						  nextPutAll: '. ' ].
			  out
				  nextPutAll: (parts size = 1
						   ifTrue: [ aString ]
						   ifFalse: [ parts last copyAfter: $" ]);
				  nextPutAll: '. results' ]
]

{ #category : 'tests' }
AvroDocumentationTest >> testEachPageHasExamplesThatRun [

	| count |
	count := 0.
	self pages do: [ :page |
			(self resultsIn: page) do: [ :each |
					count := count + 1.
					self assert: each value equals: each key ] ].
	self assert: count >= self minimumNumberOfResults
]

{ #category : 'helpers' }
AvroDocumentationTest >> variablesIn: aString [

	^ ('\w+ \:=' asRegex matchesIn: aString) collect: [ :each | each copyUpTo: Character space ] as: Set
]
