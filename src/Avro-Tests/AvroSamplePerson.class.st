"
I am a class that knows nothing of Avro. The tests of AvroMapper write and read my objects. My age has no accessors.
"
Class {
	#name : 'AvroSamplePerson',
	#superclass : 'Object',
	#instVars : [
		'fullName',
		'age',
		'address'
	],
	#category : 'Avro-Tests-Objects',
	#package : 'Avro-Tests',
	#tag : 'Objects'
}

{ #category : 'accessing' }
AvroSamplePerson >> address [

	^ address
]

{ #category : 'accessing' }
AvroSamplePerson >> address: aPoint [

	address := aPoint
]

{ #category : 'accessing' }
AvroSamplePerson >> fullName [

	^ fullName
]

{ #category : 'accessing' }
AvroSamplePerson >> fullName: aString [

	fullName := aString
]

{ #category : 'accessing' }
AvroSamplePerson >> hasAge: aNumber [

	^ age = aNumber
]

{ #category : 'accessing' }
AvroSamplePerson >> turn: aNumber [

	age := aNumber
]
