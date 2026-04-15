//
//  DaikiriCoreData.m
//  daikiri
//
//  Created by Jordi Puigdellívol on 17/4/16.
//  Copyright © 2016 revo. All rights reserved.
//

#import "DaikiriCoreData.h"

@implementation DaikiriCoreData


+ (DaikiriCoreData*) manager {
    static DaikiriCoreData *sharedMyManager = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedMyManager = [self new];
    });
    return sharedMyManager;
}

- (id)init {
    if (self = [super init]) {
        
    }
    return self;
}

- (void)useTestDatabase:(BOOL)useTestDatabase{
    _useTestDatabase            = useTestDatabase;
    _managedObjectContext       = nil;
    _persistentStoreCoordinator = nil;
}

#pragma mark - Core Data stack

@synthesize managedObjectContext        = _managedObjectContext;
@synthesize managedObjectModel          = _managedObjectModel;
@synthesize persistentStoreCoordinator  = _persistentStoreCoordinator;

- (NSURL *)applicationDocumentsDirectory {
    // The directory the application uses to store the Core Data store file. This code uses a directory named "works.revo.daikiri" in the application's documents directory.
    return [[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] lastObject];
}

- (NSURL* )applicationSupportDirectory{
    NSError *error;
    NSURL* appSupportDir = [[NSFileManager defaultManager]
                            URLForDirectory:NSApplicationSupportDirectory
                            inDomain:NSUserDomainMask
                            appropriateForURL:nil
                            create:YES
                            error:&error];
    return appSupportDir;
}

- (NSManagedObjectModel *)managedObjectModel {
    // The managed object model for the application. It is a fatal error for the application not to be able to find and load its model.
    if (_managedObjectModel != nil) {
        return _managedObjectModel;
    }
    
    _managedObjectModel = [NSManagedObjectModel mergedModelFromBundles:nil];
    return _managedObjectModel;
}

- (void) setDefaultConnection:(NSString *) connectionName {
    _persistentStoreCoordinator = nil;
    _managedObjectContext       = nil;
    _databaseName               = connectionName;
}

- (NSPersistentStoreCoordinator *)persistentStoreCoordinator {
    // The persistent store coordinator for the application. This implementation creates and returns a coordinator, having added the store for the application to it.
    if (_persistentStoreCoordinator != nil) {
        return _persistentStoreCoordinator;
    }
    
    // Create the coordinator and store
    NSString* dbFilename = [NSString stringWithFormat:@"%@.sqlite",self.getDatabaseName];
    
    //_persistentStoreCoordinator = [[NSPersistentStoreCoordinator alloc] initWithManagedObjectModel:[self managedObjectModel]];
    NSURL *storeURL         = [[self applicationSupportDirectory] URLByAppendingPathComponent:dbFilename];
    NSError *error          = nil;
    NSString *failureReason = @"There was an error creating or loading the application's saved data.";
    
    //Lightweigh migration
    NSDictionary *options = [NSDictionary dictionaryWithObjectsAndKeys:
                             [NSNumber numberWithBool:YES], NSMigratePersistentStoresAutomaticallyOption,
                             [NSNumber numberWithBool:YES], NSInferMappingModelAutomaticallyOption,
                             nil];
    
    
    _persistentStoreCoordinator = [[NSPersistentStoreCoordinator alloc] initWithManagedObjectModel:[self managedObjectModel]];
    
    //NSString* storeStype = _useTestDatabase ? NSInMemoryStoreType : NSSQLiteStoreType;
    NSString* storeStype = NSSQLiteStoreType;
    
    if( ! [_persistentStoreCoordinator addPersistentStoreWithType:storeStype configuration:nil URL:storeURL options:options error:&error] ){
        // Report any error we got.
        NSMutableDictionary *dict = [NSMutableDictionary dictionary];
        dict[NSLocalizedDescriptionKey] = @"Failed to initialize the application's saved data";
        dict[NSLocalizedFailureReasonErrorKey] = failureReason;
        dict[NSUnderlyingErrorKey] = error;
        error = [NSError errorWithDomain:@"YOUR_ERROR_DOMAIN" code:9999 userInfo:dict];
        // Replace this with code to handle the error appropriately.
        // abort() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.
        NSLog(@"Unresolved error %@, %@", error, [error userInfo]);
        abort();
    }
    
    return _persistentStoreCoordinator;
}


- (NSManagedObjectContext *)managedObjectContext {
    // Returns the managed object context for the application (which is already bound to the persistent store coordinator for the application.)
    if (_managedObjectContext != nil) {
        return _managedObjectContext;
    }
    
    NSPersistentStoreCoordinator *coordinator = [self persistentStoreCoordinator];
    if (!coordinator) {
        return nil;
    }
    
    if(_useTestDatabase){
        _managedObjectContext = [[NSManagedObjectContext alloc] initWithConcurrencyType:NSMainQueueConcurrencyType];
    }
    else{
        _managedObjectContext = [[NSManagedObjectContext alloc] initWithConcurrencyType:NSPrivateQueueConcurrencyType];
    }
    
    [_managedObjectContext setPersistentStoreCoordinator:coordinator];
    _managedObjectContext.undoManager = [NSUndoManager new];
    if(_useTestDatabase){
        [self deleteAllEntities];
    }
    return _managedObjectContext;
}

-(NSString*)databaseName{
    if(_databaseName == nil){
        _databaseName = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"];
    }
    return _databaseName;
}

#pragma mark - Core Data Saving support

- (void)saveContext {
    NSManagedObjectContext *managedObjectContext = self.managedObjectContext;
    if (managedObjectContext != nil) {
        NSError *error = nil;
        if ([managedObjectContext hasChanges] && ![managedObjectContext save:&error]) {
            // Replace this implementation with code to handle the error appropriately.
            // abort() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.
            NSLog(@"Unresolved error %@, %@", error, [error userInfo]);
            abort();
        }
    }
}

#pragma mark - Clear DB
- (void)deleteDatabase{
    [self deleteAllEntities];
    
    NSError *error      = nil;
    BOOL result         = YES;
    
    NSString* dbFilename = [NSString stringWithFormat:@"%@.sqlite",self.self.getDatabaseName];
    
    NSURL *storeURL     = [[self applicationSupportDirectory]    URLByAppendingPathComponent:dbFilename];
    NSURL *walURL       = [[storeURL URLByDeletingPathExtension] URLByAppendingPathExtension:@"sqlite-wal"];
    NSURL *shmURL       = [[storeURL URLByDeletingPathExtension] URLByAppendingPathExtension:@"sqlite-shm"];
    
    
    for (NSURL *url in @[storeURL, walURL, shmURL]) {
        if ([[NSFileManager defaultManager] fileExistsAtPath:url.path]) {
            result = [[NSFileManager defaultManager] removeItemAtURL:url error:&error];
        }
    }
    
    _managedObjectContext       = nil;
    _persistentStoreCoordinator = nil;
    _managedObjectModel         = nil;
    
}

-(void)deleteAllEntities{
    NSArray* entities = self.managedObjectModel.entities;
    for(NSEntityDescription* entity in entities) {
        NSFetchRequest* request             = [NSFetchRequest fetchRequestWithEntityName:entity.name];
        NSBatchDeleteRequest* deleteReqest  = [[NSBatchDeleteRequest alloc] initWithFetchRequest:request];
        NSError* error;
        [self.managedObjectContext executeRequest:deleteReqest error:&error];
    }
}

-(NSString*)getDatabaseName{
    return _useTestDatabase ? @"test" : self.databaseName;
}

//=======================================================
#pragma mark - Transactions
//=======================================================
- (void)beginTransaction{
    [self.managedObjectContext.undoManager beginUndoGrouping];
}
- (void)commit{
    [self.managedObjectContext.undoManager endUndoGrouping];
    [self.managedObjectContext.undoManager removeAllActions];
}
- (void)rollback{
    [self.managedObjectContext.undoManager endUndoGrouping];
    [self.managedObjectContext.undoManager undo];
}

-(void)transaction:(void(^)(void))callback{
    [self beginTransaction];
    @try{
        callback();
        [self commit];
    }
    @catch(NSException* e){
        [self rollback];
    }
}

#pragma mark - Batch insert
- (BOOL)batchInsertDictionaryRows:(NSArray<NSDictionary<NSString *, id> *> *)rows
                       entityName:(NSString *)entityName
                            error:(NSError **)error {
    if (rows.count == 0) {
        return YES;
    }
    NSManagedObjectContext *context = self.managedObjectContext;
    __block BOOL success = YES;
    __block NSError *blockErr = nil;
    [context performBlockAndWait:^{
        NSEntityDescription *entity = [NSEntityDescription entityForName:entityName inManagedObjectContext:context];
        if (!entity) {
            success = NO;
            blockErr = [NSError errorWithDomain:@"DaikiriCoreData" code:404 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"Unknown entity: %@", entityName]}];
            return;
        }
        NSMutableArray<NSDictionary<NSString *, id> *> *sanitized = [NSMutableArray arrayWithCapacity:rows.count];
        for (NSDictionary *row in rows) {
            NSMutableDictionary *one = [NSMutableDictionary dictionary];
            [entity.attributesByName enumerateKeysAndObjectsUsingBlock:^(NSString *name, NSAttributeDescription *attr, BOOL *stop) {
                id raw = row[name];
                id val = [self.class normalizedValue:raw forAttribute:attr];
                if (val != nil) {
                    one[name] = val;
                }
            }];
            [sanitized addObject:one];
        }
        NSBatchInsertRequest *req = [NSBatchInsertRequest batchInsertRequestWithEntityName:entityName objects:sanitized];
        req.resultType = NSBatchInsertRequestResultTypeStatusOnly;
        NSPersistentStoreResult *result = [context executeRequest:req error:&blockErr];
        success = (result != nil && blockErr == nil);
    }];
    if (error && blockErr) {
        *error = blockErr;
    }
    return success;
}

+ (nullable id)normalizedValue:(id)value forAttribute:(NSAttributeDescription *)attr {
    if (value == nil || value == [NSNull null]) return nil;
    switch (attr.attributeType) {
        case NSStringAttributeType: {
            if ([value isKindOfClass:NSString.class]) return value;
            if ([value isKindOfClass:NSNumber.class]) return [(NSNumber *)value stringValue];
            return [value description];
        }
        case NSInteger16AttributeType:
        case NSInteger32AttributeType:
        case NSInteger64AttributeType: {
            if ([value isKindOfClass:NSNumber.class]) return value;
            if ([value isKindOfClass:NSString.class]) return @([(NSString *)value longLongValue]);
            return nil;
        }
        case NSDecimalAttributeType: {
            if ([value isKindOfClass:NSNumber.class]) return value;
            if ([value isKindOfClass:NSString.class]) return [NSDecimalNumber decimalNumberWithString:(NSString *)value];
            return nil;
        }
        case NSDoubleAttributeType:
        case NSFloatAttributeType: {
            if ([value isKindOfClass:NSNumber.class]) return value;
            if ([value isKindOfClass:NSString.class]) return @([(NSString *)value doubleValue]);
            return nil;
        }
        case NSBooleanAttributeType: {
            if ([value isKindOfClass:NSNumber.class]) return value;
            if ([value isKindOfClass:NSString.class]) return @([(NSString *)value boolValue]);
            return nil;
        }
        case NSDateAttributeType: {
            if ([value isKindOfClass:NSDate.class]) return value;
            return nil;
        }
        case NSBinaryDataAttributeType: {
            if ([value isKindOfClass:NSData.class]) return value;
            return nil;
        }
        case NSTransformableAttributeType:
            return value;
        default:
            return value;
    }
}

@end
