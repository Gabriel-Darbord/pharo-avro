"
I run the checks with the Schema Registry of Confluent.
"
Class {
	#name : 'AvroConfluentRegistryTest',
	#superclass : 'AvroRealRegistryTestCase',
	#category : 'Avro-Registry-Checks-Checks',
	#package : 'Avro-Registry-Checks',
	#tag : 'Checks'
}

{ #category : 'accessing' }
AvroConfluentRegistryTest class >> realRegistry [

	^ AvroConfluentRegistry
]
