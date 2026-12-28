"
I test that a question is asked once, whatever happens to the process that asks it.
"
Class {
	#name : 'AvroRequestCacheTest',
	#superclass : 'TestCase',
	#instVars : [
		'cache',
		'asked'
	],
	#category : 'Avro-Registry-Tests-Registry',
	#package : 'Avro-Registry-Tests',
	#tag : 'Registry'
}

{ #category : 'helpers' }
AvroRequestCacheTest >> answersOf: anInteger asking: aBlock [
	"Let as many processes ask at the same time, and answer what each one got: a value or an error."

	| answers done |
	answers := Array new: anInteger.
	done := Semaphore new.
	1 to: anInteger do: [ :index |
			[
				[
					answers at: index put: ([ self ask: aBlock ]
							 on: Error
							 do: [ :error | error ]) ] ensure: [ done signal ] ] fork ].
	anInteger timesRepeat: [ self deny: (done waitTimeoutSeconds: 5) description: 'a process does not come back' ].
	^ answers
]

{ #category : 'helpers' }
AvroRequestCacheTest >> ask: aBlock [

	^ cache at: #key ask: [
			  asked := asked + 1.
			  aBlock value ]
]

{ #category : 'helpers' }
AvroRequestCacheTest >> leaveWith: anObject [

	self ask: [ ^ anObject ]
]

{ #category : 'running' }
AvroRequestCacheTest >> setUp [

	super setUp.
	cache := AvroRequestCache new.
	asked := 0
]

{ #category : 'tests' }
AvroRequestCacheTest >> testAllThatWaitGetTheError [
	"Else each of them would wait for the same failure, one after the other."

	| errors |
	errors := self answersOf: 10 asking: [
			          50 milliSeconds wait.
			          self error: 'down' ].
	self assert: asked equals: 1.
	errors do: [ :each | self assert: each messageText equals: 'down' ].
	self assert: errors asIdentitySet size equals: 10.
	self assert: (self ask: [ 5 ]) equals: 5
]

{ #category : 'tests' }
AvroRequestCacheTest >> testAnswerIsKept [

	self assert: (self ask: [ 1 ]) equals: 1.
	self assert: (self ask: [ 2 ]) equals: 1.
	self assert: asked equals: 1
]

{ #category : 'tests' }
AvroRequestCacheTest >> testAnswerThatIsKnownAlready [

	cache at: #key put: 3.
	self assert: (self ask: [ 1 ]) equals: 3.
	self assert: asked equals: 0
]

{ #category : 'tests' }
AvroRequestCacheTest >> testBlockThatLeaves [
	"A return out of the block is no answer."

	self assert: (self leaveWith: 1) equals: 1.
	self assert: (self ask: [ 2 ]) equals: 2
]

{ #category : 'tests' }
AvroRequestCacheTest >> testManyProcessesAskOnce [

	self
		assert: (self answersOf: 10 asking: [
					 50 milliSeconds wait.
					 #answer ])
		equals: (Array new: 10 withAll: #answer).
	self assert: asked equals: 1
]

{ #category : 'tests' }
AvroRequestCacheTest >> testNilIsAnAnswer [

	self assert: (self ask: [ nil ]) isNil.
	self assert: (self ask: [ 2 ]) isNil
]

{ #category : 'tests' }
AvroRequestCacheTest >> testProcessThatIsStopped [
	"One of those that wait has to ask, and the others wait for it."

	| first answers |
	first := [ self ask: [ Semaphore new wait ] ] fork.
	10 milliSeconds wait.
	self assert: asked equals: 1.
	[
		20 milliSeconds wait.
		first terminate ] fork.
	answers := self answersOf: 5 asking: [
			           20 milliSeconds wait.
			           #answer ].
	self assert: answers equals: (Array new: 5 withAll: #answer).
	self assert: asked equals: 2
]

{ #category : 'tests' }
AvroRequestCacheTest >> testProcessThatWaitsIsStopped [

	| waiting answers |
	waiting := [
		           10 milliSeconds wait.
		           self ask: [ #other ] ] fork.
	[
		20 milliSeconds wait.
		waiting terminate ] fork.
	answers := self answersOf: 3 asking: [
			           50 milliSeconds wait.
			           #answer ].
	self assert: answers equals: (Array new: 3 withAll: #answer).
	self assert: asked equals: 1
]

{ #category : 'tests' }
AvroRequestCacheTest >> testRemoveAll [

	self ask: [ 1 ].
	cache removeAll.
	self assert: (self ask: [ 2 ]) equals: 2
]
