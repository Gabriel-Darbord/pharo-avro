"
I read a value of a union of the writer. My branches are those of the writer, and each one reads its value as the reader wants it.
"
Class {
	#name : 'AvroResolvedUnion',
	#superclass : 'AvroResolvedSchema',
	#instVars : [
		'branches'
	],
	#category : 'Avro-Resolution',
	#package : 'Avro',
	#tag : 'Resolution'
}

{ #category : 'accessing' }
AvroResolvedUnion >> branches: anArray [

	branches := anArray
]

{ #category : 'reading' }
AvroResolvedUnion >> readPlainFrom: aDecoder [

	^ (branches at: (writerSchema readIndexFrom: aDecoder)) readFrom: aDecoder
]
