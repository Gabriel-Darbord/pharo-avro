"
I am a container with Confluent's client for Python, which shares the network of AvroRealBroker. The script registry/client.py is in me.

```
AvroPythonClient current run: 'write' topic: 'orders' with: AvroConfluentRegistry current
```
"
Class {
	#name : 'AvroPythonClient',
	#superclass : 'TCContainerResource',
	#category : 'Avro-Registry-Checks-Containers',
	#package : 'Avro-Registry-Checks',
	#tag : 'Containers'
}

{ #category : 'testing' }
AvroPythonClient class >> lastsWholeRun [

	^ true
]

{ #category : 'accessing' }
AvroPythonClient class >> resources [

	^ { AvroRealBroker }
]

{ #category : 'instance creation' }
AvroPythonClient >> newContainer [

	^ (AvroRealBroker current containerBeside:
			   'python:3.13.17-slim-trixie@sha256:d98cc29d3266e535dd9da1099688d9cb3ca4753813571e071763d17725460962')
		  entrypoint: #( 'sleep' 'infinity' );
		  yourself
]

{ #category : 'running' }
AvroPythonClient >> prepareContainer: aContainer [

	self
		run: 'pip install --quiet --root-user-action=ignore --disable-pip-version-check --require-hashes -r /registry/requirements.txt'
		in: aContainer
]

{ #category : 'private' }
AvroPythonClient >> run: aCommand in: aContainer [

	| result |
	result := aContainer run: aCommand.
	result isSuccess ifFalse: [
			^ self error: ('{1} ended with {2}: {3}{4}' format: {
						   aCommand.
						   result exitCode.
						   result output.
						   result errorOutput }) ].
	^ result output
]

{ #category : 'operations' }
AvroPythonClient >> run: aCommand topic: aTopic with: aRealRegistry [
	"The command is write or read. Read signals an error when the orders of the topic are wrong."

	aRealRegistry authority ifNotNil: [ :certificate |
		self run: ('echo {1} | base64 -d > /tmp/ca.pem' format: { certificate base64Encoded }) in: self container ].
	^ self
		  run: (String streamContents: [ :stream |
					   aRealRegistry environment do: [ :each | stream << each key << '=' << each value << ' ' ].
					   stream << 'python /registry/client.py ' << aCommand << ' ' << aTopic ])
		  in: self container
]
