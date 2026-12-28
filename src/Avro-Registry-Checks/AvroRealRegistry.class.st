"
I am a schema registry in a container that shares the network of AvroRealBroker, for all the checks of a run. A subclass says which registry it is.

```
AvroConfluentRegistry current newRegistry subjects
```
"
Class {
	#name : 'AvroRealRegistry',
	#superclass : 'TCContainerResource',
	#category : 'Avro-Registry-Checks-Containers',
	#package : 'Avro-Registry-Checks',
	#tag : 'Containers'
}

{ #category : 'testing' }
AvroRealRegistry class >> isAbstract [

	^ self == AvroRealRegistry
]

{ #category : 'testing' }
AvroRealRegistry class >> lastsWholeRun [

	^ true
]

{ #category : 'accessing' }
AvroRealRegistry class >> resources [

	^ { AvroRealBroker }
]

{ #category : 'accessing' }
AvroRealRegistry >> address [
	"For the clients of this image."

	^ AvroRealBroker current container addressFor: self port
]

{ #category : 'accessing' }
AvroRealRegistry >> authority [
	"The certificate that a client has to trust, or nil for a registry without TLS."

	^ nil
]

{ #category : 'testing' }
AvroRealRegistry >> canRegister [
	"The subject is a new one, because a registry that cannot write yet still answers for what it has."

	^ [
		  (self newRegistry subject: 'ready-' , UUID new asString36) register: (AvroSchema fromString: '"string"').
		  true ]
		  on: AvroRegistryUnavailableError
		  do: [ false ]
]

{ #category : 'accessing' }
AvroRealRegistry >> environment [
	"What tells registry/client.py where I am."

	^ { ('REGISTRY_URL' -> ('http://localhost:{1}' format: { self port })) }
]

{ #category : 'accessing' }
AvroRealRegistry >> image [

	^ self subclassResponsibility
]

{ #category : 'instance creation' }
AvroRealRegistry >> newContainer [

	^ (AvroRealBroker current containerBeside: self image)
		  entrypoint: {
				  'bash'.
				  ('/registry/' , self script) };
		  yourself
]

{ #category : 'instance creation' }
AvroRealRegistry >> newRegistry [
	"A client that has asked for nothing yet."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
AvroRealRegistry >> port [

	^ self subclassResponsibility
]

{ #category : 'running' }
AvroRealRegistry >> prepareContainer: aContainer [

	self waitUntilReady: aContainer
]

{ #category : 'accessing' }
AvroRealRegistry >> script [

	^ self subclassResponsibility
]

{ #category : 'operations' }
AvroRealRegistry >> signal: aString [
	"Send a signal to the registry. When it ends, the script starts it again."

	self container run: ('kill -{1} $(cat /tmp/registry.pid)' format: { aString })
]

{ #category : 'operations' }
AvroRealRegistry >> waitUntilReady [

	self waitUntilReady: self container
]

{ #category : 'running' }
AvroRealRegistry >> waitUntilReady: aContainer [
	"A registry can answer before it can write."

	| end |
	container := aContainer.
	end := DateAndTime now + 2 minutes.
	[ self canRegister ] whileFalse: [
			DateAndTime now > end ifTrue: [ ^ self error: 'the registry does not start' ].
			200 milliSeconds wait ]
]
