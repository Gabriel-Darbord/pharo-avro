"
I say that a schema registry refused a request, or that its answer cannot be used.

My statusCode is the one of HTTP. My errorCode is the number that the registry gives to the reason, such as 40401 for a subject that it does not have. Each of them is nil when the answer had none.

```
[ ((AvroSchemaRegistry on: 'http://localhost:8081') subject: 'nobody') latest ]
	on: AvroRegistryError
	do: [ :error | error errorCode ]
```
"
Class {
	#name : 'AvroRegistryError',
	#superclass : 'AvroError',
	#instVars : [
		'statusCode',
		'errorCode'
	],
	#category : 'Avro-Registry-Errors',
	#package : 'Avro-Registry',
	#tag : 'Errors'
}

{ #category : 'accessing' }
AvroRegistryError >> errorCode [

	^ errorCode
]

{ #category : 'accessing' }
AvroRegistryError >> errorCode: anIntegerOrNil [

	errorCode := anIntegerOrNil
]

{ #category : 'accessing' }
AvroRegistryError >> statusCode [

	^ statusCode
]

{ #category : 'accessing' }
AvroRegistryError >> statusCode: anIntegerOrNil [

	statusCode := anIntegerOrNil
]
