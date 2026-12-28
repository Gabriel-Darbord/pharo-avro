"
I am one question, for all the processes that want its answer at the same time. One of them asks. The others wait, and get the same answer or the same error.

```
| request |
request := AvroSharedRequest new.
request addWaiter.
[ request answer: 42 ] fork.
request waitForAnswer.
request answer
```

I am finished without an answer and without an error when the process that asked was stopped. Then waitForAnswer answers false, and one of the others has to ask.

I am changed only by my AvroRequestCache, which sees to it that one process does it at a time.
"
Class {
	#name : 'AvroSharedRequest',
	#superclass : 'Object',
	#instVars : [
		'semaphore',
		'waiting',
		'isFinished',
		'hasAnswer',
		'answer',
		'error'
	],
	#category : 'Avro-Registry-Requests',
	#package : 'Avro-Registry',
	#tag : 'Requests'
}

{ #category : 'waiting' }
AvroSharedRequest >> addWaiter [
	"Each process that comes sends this once and then waits once."

	isFinished
		ifTrue: [ semaphore signal ]
		ifFalse: [ waiting := waiting + 1 ]
]

{ #category : 'accessing' }
AvroSharedRequest >> answer [

	^ answer
]

{ #category : 'asking' }
AvroSharedRequest >> answer: anObject [

	answer := anObject.
	hasAnswer := true.
	self finish
]

{ #category : 'asking' }
AvroSharedRequest >> failWith: anErrorOrNil [
	"Without an error, the process that asked was stopped."

	error := anErrorOrNil.
	self finish
]

{ #category : 'asking' }
AvroSharedRequest >> finish [
	"A process that waited and was stopped leaves a signal, which does no harm: I finish once."

	isFinished := true.
	waiting timesRepeat: [ semaphore signal ]
]

{ #category : 'initialization' }
AvroSharedRequest >> initialize [

	super initialize.
	semaphore := Semaphore new.
	waiting := 0.
	isFinished := false.
	hasAnswer := false
]

{ #category : 'testing' }
AvroSharedRequest >> isFinished [

	^ isFinished
]

{ #category : 'waiting' }
AvroSharedRequest >> waitForAnswer [
	"Answer whether there is an answer. An error belongs to the process that signals it, so each one gets a copy."

	semaphore wait.
	error ifNotNil: [ error copy signal ].
	^ hasAnswer
]
