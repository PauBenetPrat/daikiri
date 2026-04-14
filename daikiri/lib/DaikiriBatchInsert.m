#import "Daikiri.h"
#import "DaikiriCoreData.h"
#import <CoreData/CoreData.h>

NSString * const DaikiriBatchInsertErrorDomain = @"DaikiriBatchInsert";

@implementation Daikiri (BatchInsert)

+ (id)daikiri_convertValue:(id)value forAttribute:(NSAttributeDescription *)attr {
    if (value == nil || value == [NSNull null]) {
        return nil;
    }
    NSAttributeType t = attr.attributeType;
    if (t == NSStringAttributeType) {
        if ([value isKindOfClass:NSString.class]) {
            return value;
        }
        return [value description];
    }
    if (t == NSBooleanAttributeType) {
        if ([value isKindOfClass:NSNumber.class]) {
            return @([value boolValue]);
        }
        if ([value isKindOfClass:NSString.class]) {
            return @([value boolValue]);
        }
        return nil;
    }
    if (t == NSInteger16AttributeType || t == NSInteger32AttributeType || t == NSInteger64AttributeType) {
        if ([value isKindOfClass:NSNumber.class]) {
            return value;
        }
        if ([value isKindOfClass:NSString.class]) {
            return @([value integerValue]);
        }
        return nil;
    }
    if (t == NSDecimalAttributeType || t == NSDoubleAttributeType || t == NSFloatAttributeType) {
        if ([value isKindOfClass:NSNumber.class]) {
            if (t == NSDecimalAttributeType) {
                return [NSDecimalNumber decimalNumberWithDecimal:[value decimalValue]];
            }
            return value;
        }
        if ([value isKindOfClass:NSString.class]) {
            return [NSDecimalNumber decimalNumberWithString:(NSString *)value];
        }
        return nil;
    }
    if (t == NSDateAttributeType || t == NSTransformableAttributeType) {
        return value;
    }
    if (t == NSBinaryDataAttributeType) {
        return value;
    }
    return value;
}

+ (NSArray<NSDictionary *> *)daikiri_sanitizedDictionariesFromRows:(NSArray<NSDictionary *> *)rows
                                                          entity:(NSEntityDescription *)entity {
    NSMutableArray<NSDictionary *> *out = [NSMutableArray arrayWithCapacity:rows.count];
    NSDictionary<NSString *, NSAttributeDescription *> *attrs = entity.attributesByName;
    for (NSDictionary *source in rows) {
        NSMutableDictionary *row = [NSMutableDictionary dictionaryWithCapacity:source.count];
        for (NSString *key in source) {
            NSAttributeDescription *attr = attrs[key];
            if (!attr) {
                continue;
            }
            id converted = [self daikiri_convertValue:source[key] forAttribute:attr];
            if (converted != nil) {
                row[key] = converted;
            }
        }
        if (row[@"id"] != nil) {
            [out addObject:row];
        }
    }
    return out;
}

+ (BOOL)batchInsertDictionaryRows:(NSArray<NSDictionary *> *)rows entityName:(NSString *)entityName error:(NSError **)error {
    if (rows.count == 0) {
        return YES;
    }
    NSManagedObjectContext *moc = [DaikiriCoreData manager].managedObjectContext;
    NSManagedObjectModel *model = moc.persistentStoreCoordinator.managedObjectModel;
    NSEntityDescription *entity = model.entitiesByName[entityName];
    if (!entity) {
        if (error) {
            *error = [NSError errorWithDomain:DaikiriBatchInsertErrorDomain code:1 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"Unknown entity %@", entityName]}];
        }
        return NO;
    }
    NSArray<NSDictionary *> *objects = [self daikiri_sanitizedDictionariesFromRows:rows entity:entity];
    if (objects.count == 0) {
        return YES;
    }
    NSBatchInsertRequest *request = [NSBatchInsertRequest batchInsertRequestWithEntityName:entityName objects:objects];
    request.resultType = NSBatchInsertRequestResultTypeStatusOnly;
    __block BOOL ok = NO;
    __block NSError *innerError = nil;
    [moc performBlockAndWait:^{
        NSPersistentStoreResult *result = [moc executeRequest:request error:&innerError];
        ok = (result != nil && innerError == nil);
    }];
    if (!ok && error) {
        *error = innerError;
    }
    return ok;
}

@end
