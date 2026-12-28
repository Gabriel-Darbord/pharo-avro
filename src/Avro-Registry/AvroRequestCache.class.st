"
I ask each question once and keep the answer, also when many processes want it at the same moment.

```
| cache |
cache := AvroRequestCache new.
cache at: 'six' ask: [ 1 + 5 ].
cache at: 'six' ask: [ self error: 'I know it already' ]
```

An error is not kept. The processes that wait get it too, so that they do not wait for the same failure one after the other, and the next one asks again.
"
Class {
	#name : 'AvroRequestCache',
	#superclass : 'Object',
	#instVars : [
		'requests',
		'mutex'
	],
	#category : 'Avro-Registry-Requests',
	#package : 'Avro-Registry',
	#tag : 'Requests'
}

{ #category : 'private' }
AvroRequestCache >> ask: aBlock for: aRequest at: aKey [

	| answer |
	answer := aBlock
		          on: Error
		          do: [ :error |
				          self forget: aRequest at: aKey with: error.
				          error pass ].
	mutex critical: [ aRequest answer: answer ]
]

{ #category : 'accessing' }
AvroRequestCache >> at: aKey ask: aBlock [
	"Answer what the block answered the first time. The block must not ask me for the same key."

	| request mine |
	mine := nil.
	^ [
		  [
			  request := self requestAt: aKey ifNew: [ :new | mine := new ].
			  mine isNotNil or: [ request waitForAnswer ] ] whileFalse.
		  mine ifNotNil: [ self ask: aBlock for: mine at: aKey ].
		  request answer ] ifCurtailed: [ mine ifNotNil: [ self forget: mine at: aKey with: nil ] ]
]

{ #category : 'accessing' }
AvroRequestCache >> at: aKey put: anObject [
	"Keep an answer that is known already. A process that is asking the same question answers its own waiters."

	mutex critical: [
			requests at: aKey put: (AvroSharedRequest new
					 answer: anObject;
					 yourself) ].
	^ anObject
]

{ #category : 'private' }
AvroRequestCache >> forget: aRequest at: aKey with: anErrorOrNil [
	"The key can have a newer request already."

	mutex critical: [
			aRequest isFinished ifFalse: [
					(requests at: aKey ifAbsent: [ nil ]) == aRequest ifTrue: [ requests removeKey: aKey ].
					aRequest failWith: anErrorOrNil ] ]
]

{ #category : 'initialization' }
AvroRequestCache >> initialize [

	super initialize.
	requests := Dictionary new.
	mutex := Mutex new
]

{ #category : 'removing' }
AvroRequestCache >> removeAll [
	"Ask everything again. Who waits already gets the answer that comes."

	mutex critical: [ requests := Dictionary new ]
]

{ #category : 'removing' }
AvroRequestCache >> removeKey: aKey [
	"Ask this one again, because its answer was of no use."

	mutex critical: [ requests removeKey: aKey ifAbsent: [ ] ]
]

{ #category : 'private' }
AvroRequestCache >> requestAt: aKey ifNew: aBlock [
	"Give the block the request when nobody has asked yet, before anybody can see it."

	^ mutex critical: [
			  requests
				  at: aKey
				  ifPresent: [ :request |
						  request addWaiter.
						  request ]
				  ifAbsent: [
						  | new |
						  new := AvroSharedRequest new.
						  aBlock value: new.
						  requests at: aKey put: new ] ]
]
